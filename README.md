# Music Composer

Music Composer is an IP registry smart contract for music composition ownership and royalty distribution tracking built on the Stacks blockchain using Clarity.

## Description

This smart contract provides a decentralized system for registering music compositions, managing ownership rights, and distributing royalties among multiple stakeholders. It enables composers, producers, and other contributors to establish verifiable ownership claims and automate royalty payments based on predetermined percentage splits.

## Features

- **Composition Registration**: Register new music compositions with metadata and ownership details
- **Multi-Owner Support**: Support for up to 10 owners per composition with percentage-based ownership splits
- **Ownership Transfers**: Transfer ownership percentages between parties with validation
- **Royalty Distribution**: Automated royalty distribution based on ownership percentages
- **Royalty Withdrawal**: Individual withdrawal of accumulated royalty balances
- **Ownership Tracking**: Complete audit trail of ownership changes and royalty distributions
- **Metadata Support**: Optional metadata URI support for additional composition information

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Maximum Owners per Composition**: 10
- **Title Length**: Maximum 100 ASCII characters
- **Metadata URI Length**: Maximum 200 ASCII characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd music-composer
```

2. Navigate to the contract directory:
```bash
cd music-composer_contract
```

3. Verify the project setup:
```bash
clarinet check
```

## Usage Examples

### Register a New Composition

```clarity
;; Register a composition with title and optional metadata URI
(contract-call? .music-composer register-composition
  "My Song Title"
  (some "https://metadata.example.com/song1"))
```

### Transfer Ownership

```clarity
;; Transfer 25% ownership to another principal
(contract-call? .music-composer transfer-ownership
  u1                    ;; composition-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; to principal
  u25)                  ;; percentage
```

### Distribute Royalties

```clarity
;; Distribute 1000 micro-STX in royalties for composition ID 1
(contract-call? .music-composer distribute-royalties
  u1      ;; composition-id
  u1000)  ;; amount
```

### Withdraw Royalties

```clarity
;; Withdraw accumulated royalties for composition ID 1
(contract-call? .music-composer withdraw-royalties u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-composition`
Registers a new music composition in the registry.

**Parameters:**
- `title` (string-ascii 100): The composition title
- `metadata-uri` (optional string-ascii 200): Optional metadata URI

**Returns:** `(response uint uint)` - Composition ID on success

#### `transfer-ownership`
Transfers ownership percentage from the caller to another principal.

**Parameters:**
- `composition-id` (uint): The composition identifier
- `to` (principal): Recipient of the ownership
- `percentage` (uint): Percentage to transfer (1-100)

**Returns:** `(response bool uint)` - True on success

#### `distribute-royalties`
Distributes royalties to all owners of a composition based on their ownership percentages.

**Parameters:**
- `composition-id` (uint): The composition identifier
- `amount` (uint): Total royalty amount to distribute

**Returns:** `(response {...} uint)` - Distribution result

#### `withdraw-royalties`
Allows an owner to withdraw their accumulated royalty balance.

**Parameters:**
- `composition-id` (uint): The composition identifier

**Returns:** `(response uint uint)` - Withdrawn amount on success

### Read-Only Functions

#### `get-composition`
Retrieves composition details by ID.

#### `get-ownership`
Gets ownership percentage for a specific owner and composition.

#### `get-composition-owners`
Returns all owners of a composition.

#### `get-royalty-settings`
Retrieves royalty settings and statistics for a composition.

#### `get-royalty-balance`
Gets the current royalty balance for a recipient.

#### `get-next-composition-id`
Returns the next available composition ID.

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Test contract functions:
```clarity
(contract-call? .music-composer register-composition "Test Song" none)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Access Control
- Only composition owners can transfer their ownership percentages
- Only the contract deployer has special privileges (contract-owner constant)
- All ownership transfers are validated for sufficient balance

### Validation Checks
- Ownership percentages must be between 1-100
- Maximum of 10 owners per composition
- Title and metadata URI length limits enforced
- Balance validation before royalty withdrawals

### Considerations
- The current implementation tracks royalty balances but does not implement actual STX transfers
- Ownership percentages are not automatically validated to sum to 100%
- No built-in dispute resolution mechanism
- Metadata URIs are not validated for accessibility or format

### Audit Recommendations
Before deploying to mainnet:
- Implement actual token transfer functionality for royalty withdrawals
- Add validation to ensure ownership percentages sum to 100%
- Consider implementing time-based ownership locks
- Add emergency pause functionality
- Implement comprehensive test coverage

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Composition not found
- `u102`: Unauthorized operation
- `u103`: Resource already exists
- `u104`: Invalid percentage value
- `u105`: Invalid recipient specified

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License.