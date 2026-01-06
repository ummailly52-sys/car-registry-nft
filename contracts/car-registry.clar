;; Car Registry NFT Smart Contract
;; A comprehensive vehicle registration and management system using NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-already-registered (err u103))
(define-constant err-invalid-transfer (err u104))
(define-constant err-registration-expired (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-fine-not-found (err u107))
(define-constant err-fine-already-paid (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-invalid-vehicle-data (err u110))

;; Token name and symbol
(define-non-fungible-token vehicle-nft uint)

;; Data variables
(define-data-var token-id-nonce uint u0)
(define-data-var fine-id-nonce uint u0)
(define-data-var registration-fee uint u100000000) ;; 100 STX in microSTX
(define-data-var renewal-period uint u31536000) ;; 1 year in seconds
(define-data-var total-vehicles-registered uint u0)
(define-data-var total-fines-issued uint u0)
(define-data-var total-fines-collected uint u0)

;; Data maps
(define-map vehicle-data
  uint
  {
    vin: (string-ascii 17),
    make: (string-ascii 30),
    model: (string-ascii 30),
    year: uint,
    color: (string-ascii 20),
    plate-number: (string-ascii 10),
    mileage: uint,
    registration-expiry: uint,
    total-fines: uint,
    registration-date: uint
  }
)

(define-map vin-to-token-id (string-ascii 17) uint)

(define-map plate-to-token-id (string-ascii 10) uint)

(define-map fine-records
  uint
  {
    vehicle-token-id: uint,
    amount: uint,
    description: (string-ascii 100),
    issue-date: uint,
    paid: bool,
    paid-date: (optional uint)
  }
)

(define-map vehicle-fines uint (list 50 uint))

(define-map transfer-history
  uint
  (list 20 {
    from: principal,
    to: principal,
    timestamp: uint
  })
)

(define-map renewal-history
  uint
  (list 30 {
    renewal-date: uint,
    expiry-date: uint,
    fee-paid: uint
  })
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (validate-vin (vin (string-ascii 17)))
  (and
    (>= (len vin) u17)
    (<= (len vin) u17)
  )
)

(define-private (validate-plate (plate (string-ascii 10)))
  (and
    (> (len plate) u0)
    (<= (len plate) u10)
  )
)

(define-private (is-registration-valid (expiry uint))
  (> expiry stacks-block-height)
)

;; Public functions

;; Register a new vehicle and mint NFT
(define-public (register-vehicle
  (vin (string-ascii 17))
  (make (string-ascii 30))
  (model (string-ascii 30))
  (year uint)
  (color (string-ascii 20))
  (plate-number (string-ascii 10))
  (initial-mileage uint)
)
  (let
    (
      (new-token-id (+ (var-get token-id-nonce) u1))
      (expiry-date (+ stacks-block-height (var-get renewal-period)))
    )
    ;; Validate inputs
    (asserts! (validate-vin vin) err-invalid-vehicle-data)
    (asserts! (validate-plate plate-number) err-invalid-vehicle-data)
    (asserts! (> year u1900) err-invalid-vehicle-data)
    (asserts! (> (len make) u0) err-invalid-vehicle-data)
    (asserts! (> (len model) u0) err-invalid-vehicle-data)
    
    ;; Check if VIN or plate already registered
    (asserts! (is-none (map-get? vin-to-token-id vin)) err-already-registered)
    (asserts! (is-none (map-get? plate-to-token-id plate-number)) err-already-registered)
    
    ;; Mint NFT
    (try! (nft-mint? vehicle-nft new-token-id tx-sender))
    
    ;; Store vehicle data
    (map-set vehicle-data new-token-id
      {
        vin: vin,
        make: make,
        model: model,
        year: year,
        color: color,
        plate-number: plate-number,
        mileage: initial-mileage,
        registration-expiry: expiry-date,
        total-fines: u0,
        registration-date: stacks-block-height
      }
    )
    
    ;; Map VIN and plate to token ID
    (map-set vin-to-token-id vin new-token-id)
    (map-set plate-to-token-id plate-number new-token-id)
    
    ;; Initialize empty lists
    (map-set vehicle-fines new-token-id (list))
    (map-set transfer-history new-token-id (list))
    (map-set renewal-history new-token-id (list))
    
    ;; Update counters
    (var-set token-id-nonce new-token-id)
    (var-set total-vehicles-registered (+ (var-get total-vehicles-registered) u1))
    
    (ok new-token-id)
  )
)

;; Transfer vehicle ownership
(define-public (transfer-vehicle (token-id uint) (recipient principal))
  (let
    (
      (current-owner (unwrap! (nft-get-owner? vehicle-nft token-id) err-token-not-found))
      (vehicle-info (unwrap! (map-get? vehicle-data token-id) err-token-not-found))
      (current-history (default-to (list) (map-get? transfer-history token-id)))
    )
    ;; Verify sender is current owner
    (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
    
    ;; Verify registration is valid
    (asserts! (is-registration-valid (get registration-expiry vehicle-info)) err-registration-expired)
    
    ;; Verify recipient is valid
    (asserts! (not (is-eq recipient tx-sender)) err-invalid-transfer)
    
    ;; Transfer NFT
    (try! (nft-transfer? vehicle-nft token-id tx-sender recipient))
    
    ;; Update transfer history
    (map-set transfer-history token-id
      (unwrap-panic (as-max-len?
        (append current-history {
          from: tx-sender,
          to: recipient,
          timestamp: stacks-block-height
        })
        u20
      ))
    )
    
    (ok true)
  )
)

;; Renew vehicle registration
(define-public (renew-registration (token-id uint))
  (let
    (
      (owner (unwrap! (nft-get-owner? vehicle-nft token-id) err-token-not-found))
      (vehicle-info (unwrap! (map-get? vehicle-data token-id) err-token-not-found))
      (renewal-fee (var-get registration-fee))
      (new-expiry (+ (get registration-expiry vehicle-info) (var-get renewal-period)))
      (current-renewal-history (default-to (list) (map-get? renewal-history token-id)))
    )
    ;; Verify sender is owner
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    
    ;; Update vehicle data with new expiry
    (map-set vehicle-data token-id
      (merge vehicle-info { registration-expiry: new-expiry })
    )
    
    ;; Update renewal history
    (map-set renewal-history token-id
      (unwrap-panic (as-max-len?
        (append current-renewal-history {
          renewal-date: stacks-block-height,
          expiry-date: new-expiry,
          fee-paid: renewal-fee
        })
        u30
      ))
    )
    
    (ok new-expiry)
  )
)

;; Issue a fine for a vehicle
(define-public (issue-fine
  (token-id uint)
  (amount uint)
  (description (string-ascii 100))
)
  (let
    (
      (new-fine-id (+ (var-get fine-id-nonce) u1))
      (vehicle-info (unwrap! (map-get? vehicle-data token-id) err-token-not-found))
      (current-fines (default-to (list) (map-get? vehicle-fines token-id)))
    )
    ;; Only contract owner can issue fines
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Create fine record
    (map-set fine-records new-fine-id
      {
        vehicle-token-id: token-id,
        amount: amount,
        description: description,
        issue-date: stacks-block-height,
        paid: false,
        paid-date: none
      }
    )
    
    ;; Add fine to vehicle's fine list
    (map-set vehicle-fines token-id
      (unwrap-panic (as-max-len?
        (append current-fines new-fine-id)
        u50
      ))
    )
    
    ;; Update vehicle total fines
    (map-set vehicle-data token-id
      (merge vehicle-info {
        total-fines: (+ (get total-fines vehicle-info) amount)
      })
    )
    
    ;; Update counters
    (var-set fine-id-nonce new-fine-id)
    (var-set total-fines-issued (+ (var-get total-fines-issued) u1))
    
    (ok new-fine-id)
  )
)

;; Pay a fine
(define-public (pay-fine (fine-id uint))
  (let
    (
      (fine-info (unwrap! (map-get? fine-records fine-id) err-fine-not-found))
      (token-id (get vehicle-token-id fine-info))
      (owner (unwrap! (nft-get-owner? vehicle-nft token-id) err-token-not-found))
      (vehicle-info (unwrap! (map-get? vehicle-data token-id) err-token-not-found))
    )
    ;; Verify sender is vehicle owner
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    
    ;; Verify fine is not already paid
    (asserts! (not (get paid fine-info)) err-fine-already-paid)
    
    ;; Update fine record
    (map-set fine-records fine-id
      (merge fine-info {
        paid: true,
        paid-date: (some stacks-block-height)
      })
    )
    
    ;; Update vehicle total fines (subtract paid amount)
    (map-set vehicle-data token-id
      (merge vehicle-info {
        total-fines: (- (get total-fines vehicle-info) (get amount fine-info))
      })
    )
    
    ;; Update collected fines counter
    (var-set total-fines-collected (+ (var-get total-fines-collected) (get amount fine-info)))
    
    (ok true)
  )
)

;; Update vehicle mileage
(define-public (update-mileage (token-id uint) (new-mileage uint))
  (let
    (
      (owner (unwrap! (nft-get-owner? vehicle-nft token-id) err-token-not-found))
      (vehicle-info (unwrap! (map-get? vehicle-data token-id) err-token-not-found))
    )
    ;; Verify sender is owner
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    
    ;; Verify new mileage is greater than current
    (asserts! (>= new-mileage (get mileage vehicle-info)) err-invalid-vehicle-data)
    
    ;; Update mileage
    (map-set vehicle-data token-id
      (merge vehicle-info { mileage: new-mileage })
    )
    
    (ok true)
  )
)

;; Admin function to update registration fee
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-amount)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

;; Admin function to update renewal period
(define-public (set-renewal-period (new-period uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-amount)
    (var-set renewal-period new-period)
    (ok true)
  )
)

;; Read-only functions

;; Get vehicle information
(define-read-only (get-vehicle-info (token-id uint))
  (ok (map-get? vehicle-data token-id))
)

;; Get vehicle owner
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? vehicle-nft token-id))
)

;; Get token ID by VIN
(define-read-only (get-token-by-vin (vin (string-ascii 17)))
  (ok (map-get? vin-to-token-id vin))
)

;; Get token ID by plate number
(define-read-only (get-token-by-plate (plate (string-ascii 10)))
  (ok (map-get? plate-to-token-id plate))
)

;; Get fine information
(define-read-only (get-fine-info (fine-id uint))
  (ok (map-get? fine-records fine-id))
)

;; Get all fines for a vehicle
(define-read-only (get-vehicle-fines (token-id uint))
  (ok (map-get? vehicle-fines token-id))
)

;; Get transfer history
(define-read-only (get-transfer-history (token-id uint))
  (ok (map-get? transfer-history token-id))
)

;; Get renewal history
(define-read-only (get-renewal-history (token-id uint))
  (ok (map-get? renewal-history token-id))
)

;; Get registration fee
(define-read-only (get-registration-fee)
  (ok (var-get registration-fee))
)

;; Get renewal period
(define-read-only (get-renewal-period)
  (ok (var-get renewal-period))
)

;; Get total vehicles registered
(define-read-only (get-total-vehicles)
  (ok (var-get total-vehicles-registered))
)

;; Get total fines issued
(define-read-only (get-total-fines-issued)
  (ok (var-get total-fines-issued))
)

;; Get total fines collected
(define-read-only (get-total-fines-collected)
  (ok (var-get total-fines-collected))
)

;; Get current token nonce
(define-read-only (get-last-token-id)
  (ok (var-get token-id-nonce))
)

;; Check if registration is valid
(define-read-only (is-registration-active (token-id uint))
  (match (map-get? vehicle-data token-id)
    vehicle-info (ok (is-registration-valid (get registration-expiry vehicle-info)))
    (err err-token-not-found)
  )
)

;; Get outstanding fines for a vehicle
(define-read-only (get-outstanding-fines (token-id uint))
  (match (map-get? vehicle-data token-id)
    vehicle-info (ok (get total-fines vehicle-info))
    (err err-token-not-found)
  )
)

;; title: car-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

