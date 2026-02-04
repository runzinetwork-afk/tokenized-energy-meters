A blockchain-based solution for tracking and automating peer-to-peer energy sales within microgrids. This smart contract system enables prosumers (producer-consumers) to tokenize their excess energy production, sell it directly to other grid participants, and maintain transparent records of all energy transactions.

## Overview

The Tokenized Energy Meters system transforms traditional energy distribution by:

- **Energy Tokenization**: Converting kilowatt-hours (kWh) into blockchain-based energy tokens
- **Peer-to-Peer Trading**: Direct energy sales between prosumers without intermediaries
- **Smart Metering**: Automated tracking of energy production, consumption, and balance
- **Dynamic Pricing**: Market-driven energy pricing based on supply and demand
- **Settlement Automation**: Instant payment processing for energy transactions
- **Grid Management**: Tracking of microgrid participants and their energy flow

## Core Features

### Energy Producer Registration
Prosumers register their smart meters with the contract, establishing their identity and capacity within the microgrid.

### Energy Production Recording
Producers log their energy generation, which gets tokenized and added to their available balance for sale.

### Energy Marketplace
A decentralized marketplace where producers list energy for sale and consumers can purchase based on their needs.

### Automated Settlements
Smart contract-based payment processing that transfers tokens and STX between parties upon successful energy transactions.

### Consumption Tracking
Real-time monitoring of energy consumption, ensuring accurate billing and grid balance.

### Historical Data
Complete transaction history for auditing, analytics, and regulatory compliance.

## Technical Architecture

The system uses a single Clarity smart contract that manages:

- Meter registration and metadata
- Energy token minting and burning
- Marketplace listings and order matching
- Transaction settlement and payment processing
- Grid statistics and participant balances

## Use Cases

1. **Residential Solar Prosumers**: Homeowners with solar panels selling excess energy to neighbors
2. **Community Microgrids**: Local energy networks with multiple renewable sources
3. **Industrial Facilities**: Factories with backup generators monetizing spare capacity
4. **EV Charging Stations**: Vehicle-to-grid integration for distributed storage
5. **Renewable Farms**: Wind and solar farms participating in local energy markets

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Familiarity with blockchain transactions

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Deploy to devnet for local testing:
```bash
clarinet integrate
```

## Contract Functions

### Public Functions
- `register-meter`: Register a new smart energy meter
- `record-production`: Log energy production in kWh
- `list-energy-for-sale`: Create a marketplace listing
- `purchase-energy`: Buy energy from another participant
- `record-consumption`: Log energy consumption
- `settle-transaction`: Process payment for completed energy transfer
- `update-meter-status`: Change meter operational status
- `cancel-listing`: Remove an energy listing from marketplace

### Read-Only Functions
- `get-meter-info`: Retrieve meter details and statistics
- `get-energy-balance`: Check available energy tokens
- `get-listing-details`: View marketplace listing information
- `get-transaction-history`: Access past transactions
- `get-grid-statistics`: View overall microgrid metrics
- `calculate-energy-cost`: Compute cost for energy purchase

## Security Features

- Owner-only administrative functions
- Meter ownership verification
- Balance validation before transactions
- Status checks for operational meters
- Overflow protection on arithmetic operations

## Economic Model

Energy tokens represent real kilowatt-hours of electricity. The pricing mechanism allows for:
- Fixed-price listings set by producers
- Market competition driving efficient pricing
- Transparent cost calculation before purchase
- Immediate settlement reducing counterparty risk

## Future Enhancements

While the current version focuses on core functionality, potential expansions include:
- Time-based pricing for peak/off-peak hours
- Renewable energy certification tracking
- Grid stability rewards for consistent producers
- Demand response incentives
- Carbon credit integration

## License

MIT License - Free for use and modification

## Support

For questions, issues, or contributions, please refer to the project repository.
