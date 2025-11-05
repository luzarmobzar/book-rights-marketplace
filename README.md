
A decentralized platform enabling authors to tokenize, manage, and trade intellectual property rights for their literary works. This smart contract system facilitates licensing agreements, translation rights, distribution permissions, and royalty management through blockchain technology.

## Overview

This marketplace allows authors to register their books as digital assets and create transferable rights tokens representing specific permissions. Rights buyers can acquire licenses for translation, regional distribution, audio adaptation, or complete ownership transfer while ensuring transparent royalty distribution.

## Core Features

### Author Registration & Book Management
- Authors register their identity and credentials on-chain
- Book metadata stored with ISBN, title, publication details
- Multiple rights packages can be created per book
- Full ownership tracking and transfer capabilities

### Rights Tokenization
- Authors create specific rights tokens (translation, distribution, audio, etc.)
- Each rights token includes territory, language, duration, and pricing
- Exclusive or non-exclusive licensing models supported
- Time-bound rights with automatic expiration tracking

### Marketplace Operations
- List rights tokens for sale or auction
- Purchase rights with immediate licensing transfer
- Royalty percentage configuration per rights type
- Secondary market support for rights resale

### Licensing & Compliance
- Automated license generation upon purchase
- Territory and language restrictions enforcement
- Duration tracking with active/expired status
- License verification for rights usage validation

### Royalty Distribution
- Configurable royalty splits between original and secondary rights holders
- Accumulated earnings tracking per author and book
- Withdrawal mechanism for earned royalties
- Transparent payment history

## Technical Architecture

Built entirely in Clarity smart contract language on Stacks blockchain. Uses native data structures including maps for efficient lookup, principal addresses for identity management, and uint types for financial calculations.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Configure your deployment settings in `Clarinet.toml` and use Clarinet deployment commands for testnet/mainnet deployment.

## Usage Examples

1. **Author Registration**: Call `register-author` with credentials
2. **Book Registration**: Call `register-book` with metadata and ISBN
3. **Create Rights**: Call `create-rights-token` specifying type, territory, and pricing
4. **List for Sale**: Call `list-rights` to make rights available
5. **Purchase Rights**: Buyers call `purchase-rights` with payment
6. **Claim Royalties**: Authors call `withdraw-royalties` to collect earnings

## Contract Functions

See inline documentation within the contract file for detailed function signatures and parameters.

## Security Considerations

- Principal-based authentication ensures only authorized actions
- Input validation on all public functions
- Atomic operations prevent partial state updates
- Immutable book records after registration

## License

MIT License - See LICENSE file for details

## Contributing

This is a demonstration project. For production use, conduct thorough security audits and testing.
