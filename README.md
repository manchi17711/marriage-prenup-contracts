
## Overview

This project provides a transparent, immutable, and automated system for couples to establish legally-binding marriage contracts with predefined asset distribution rules, sunset clauses, and dispute resolution mechanisms. The smart contract handles asset registration, agreement terms, and automatic enforcement of conditions.

## Core Features

### 1. Marriage Agreement Registration
- Partners can jointly register their marriage agreement on-chain
- Both parties must consent to activate the agreement
- Unique agreement ID generated for each couple
- Timestamp recording for legal validity

### 2. Asset Management
- Register individual and joint assets with ownership percentages
- Track asset values and appreciation over time
- Support for multiple asset types (property, investments, accounts)
- Immutable asset ownership records

### 3. Prenuptial Terms
- Define asset distribution percentages in case of dissolution
- Set minimum marriage duration requirements
- Configure sunset clauses that modify terms over time
- Establish vesting schedules for shared assets

### 4. Sunset Clauses
- Automatic adjustment of asset splits based on marriage duration
- Progressive ownership changes (e.g., 50/50 after 1 year, 60/40 after 5 years)
- Time-locked term modifications
- Milestone-based benefit accrual

### 5. Agreement Status Management
- Active, dissolved, or disputed states
- Dissolution initiation by either party
- Cooling-off periods before finalization
- Emergency pause mechanisms

### 6. Dispute Resolution
- On-chain dispute flagging
- Evidence submission timestamps
- Third-party arbitrator assignment capability
- Resolution recording with outcome documentation

## Technical Architecture

### Contract Structure
- Single main contract: `marriage-prenup-agreement.clar`
- Data storage using Clarity maps for scalability
- Event-driven architecture with print statements for off-chain tracking
- Read-only functions for transparency

### Security Features
- Dual-signature requirements for critical operations
- Time-locks preventing premature asset claims
- Immutable agreement terms (unless mutually amended)
- Owner-only access controls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone or navigate to project
cd marriage-prenup-contracts

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Test on devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet (ensure thorough testing first)
clarinet deploy --mainnet
```

## Usage Examples

### Creating a Marriage Agreement
Both partners call the contract to register and mutually approve their agreement with predefined terms including asset splits, duration requirements, and sunset provisions.

### Registering Assets
Each partner registers their individual assets along with any jointly-owned property, specifying current values and ownership percentages.

### Activating Sunset Clauses
As the marriage progresses, time-based conditions automatically update asset distribution ratios according to predefined schedules.

### Initiating Dissolution
Either partner can initiate dissolution, triggering a waiting period before final asset distribution according to the agreed terms and current sunset clause status.

## Smart Contract Functions

### Public Functions
- `register-marriage-agreement`: Initialize agreement between two partners
- `approve-agreement`: Both parties approve and activate the agreement
- `register-asset`: Add assets to the agreement
- `update-asset-value`: Modify asset valuations
- `initiate-dissolution`: Begin the dissolution process
- `finalize-dissolution`: Complete dissolution and trigger asset distribution
- `flag-dispute`: Mark agreement as disputed
- `resolve-dispute`: Record dispute resolution outcome

### Read-Only Functions
- `get-agreement`: Retrieve full agreement details
- `get-asset`: Fetch specific asset information
- `get-dissolution-terms`: View current distribution terms
- `get-agreement-status`: Check current state
- `calculate-split`: Compute asset distribution based on current terms
- `check-sunset-eligibility`: Determine if sunset clause applies

## Data Structures

### Agreement Data
- Partner addresses
- Registration timestamp
- Agreement status
- Sunset clause parameters
- Dissolution terms
- Asset references

### Asset Data
- Asset identifier
- Owner(s)
- Asset type
- Current valuation
- Ownership percentages
- Registration date

## Project Structure

```
marriage-prenup-contracts/
├── contracts/
│   └── marriage-prenup-agreement.clar
├── tests/
│   └── marriage-prenup-agreement.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Development

### Running Checks
```bash
clarinet check
```

### Testing
```bash
clarinet test
```

### Console Testing
```bash
clarinet console
```

## Legal Considerations

This smart contract is designed to complement, not replace, traditional legal marriage contracts. Users should:
- Consult with legal professionals in their jurisdiction
- Ensure blockchain agreements align with local marriage laws
- Understand the binding nature of on-chain commitments
- Consider legal enforceability in their region

## Security Considerations

- All transactions require explicit consent from authorized parties
- Private keys must be secured properly
- Consider multi-signature wallets for high-value assets
- Regular audits recommended for production use
- Time-locks prevent hasty decisions during emotional periods

## Contributing

This is a demonstration project. For production use, extensive legal review and security audits are required.

## License

MIT License - See LICENSE file for details

## Disclaimer

This smart contract system is provided for educational and experimental purposes. It does not constitute legal advice. Users must comply with applicable laws and regulations in their jurisdiction regarding marriage contracts and asset management.
