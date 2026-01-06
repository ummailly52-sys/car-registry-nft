
A blockchain-based vehicle ownership and management platform that tokenizes car registrations as Non-Fungible Tokens (NFTs). This system revolutionizes traditional vehicle registration by providing transparent, immutable records of ownership, automated plate renewals, and streamlined fine management.

## Overview

The Car Registry NFT contract transforms vehicle ownership into digital assets on the Stacks blockchain. Each vehicle registration becomes a unique NFT that contains comprehensive metadata about the car, owner, registration status, and associated records.

## Core Features

### Vehicle Registration as NFTs
- Mint unique NFT tokens representing individual vehicles
- Store comprehensive vehicle metadata (VIN, make, model, year, color, plate number)
- Track registration expiration dates
- Maintain vehicle mileage records

### Ownership Transfers
- Seamlessly transfer vehicle ownership between parties
- Automatic ownership history tracking
- Built-in transfer validation and authorization
- Emit events for all ownership changes

### Plate Renewal Management
- Renew vehicle registrations with automatic expiration updates
- Configurable renewal periods
- Track renewal history for each vehicle
- Payment processing for renewal fees

### Fine Management System
- Issue traffic violations and parking fines
- Track unpaid fines associated with vehicles
- Process fine payments with automatic balance updates
- Link fines to specific vehicle NFTs
- Comprehensive fine history and status tracking

### Administrative Controls
- Contract owner management functions
- Configure renewal fees and periods
- Update system parameters
- Query vehicle and fine statistics

## Technical Architecture

### Data Structures

**Vehicle NFT Metadata**
- VIN (Vehicle Identification Number)
- Make and model information
- Manufacturing year
- Vehicle color
- License plate number
- Current mileage
- Registration expiration timestamp
- Total accumulated fines

**Fine Records**
- Unique fine identifier
- Associated vehicle token ID
- Fine amount
- Violation description
- Issue timestamp
- Payment status

### Security Model

- Owner-only administrative functions
- Principal-based ownership verification
- NFT transfer authorization checks
- Payment validation for renewals and fines
- Immutable vehicle history records

## Usage

### Register a New Vehicle
Register a vehicle by providing complete metadata and minting an NFT.

### Transfer Ownership
Current owner initiates transfer to new owner's principal address.

### Renew Registration
Pay renewal fee to extend registration validity period.

### Issue Fine
Administrative function to record traffic violations or parking infractions.

### Pay Fine
Vehicle owner submits payment to clear outstanding fines.

### Query Information
Retrieve vehicle details, ownership history, fine records, and system statistics.

## Development

Built with Clarity smart contract language for the Stacks blockchain.

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
clarinet check
clarinet test
```

### Project Structure
```
car-registry-nft/
├── contracts/
│   └── car-registry.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
└── package.json
```

## Benefits

**For Vehicle Owners**
- Transparent ownership records
- Simplified transfer process
- Automated renewal reminders through expiration tracking
- Consolidated fine management

**For Authorities**
- Immutable registration records
- Efficient fine collection
- Real-time ownership verification
- Reduced administrative overhead

**For the System**
- Decentralized trust model
- Tamper-proof records
- Automated compliance
- Lower operational costs

## Smart Contract Functions

### Public Functions
- `register-vehicle`: Create new vehicle NFT
- `transfer-vehicle`: Transfer ownership
- `renew-registration`: Extend registration period
- `issue-fine`: Record violation (admin)
- `pay-fine`: Clear outstanding fine
- `update-mileage`: Record current mileage

### Read-Only Functions
- `get-vehicle-info`: Retrieve vehicle metadata
- `get-owner`: Query current owner
- `get-fines-by-vehicle`: List all fines for vehicle
- `get-total-vehicles`: Count registered vehicles
- `get-registration-fee`: Current renewal cost

## License

MIT License

## Contributing

This is an educational project demonstrating blockchain-based vehicle registry concepts.
