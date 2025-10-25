# Green Energy Credit Market

A decentralized carbon credit marketplace built on Stacks that rewards renewable energy producers with tokenized carbon credits. Corporations can purchase these credits to offset their carbon emissions, creating a transparent and verifiable carbon offset ecosystem.

## Overview

The Green Energy Credit Market connects renewable energy producers with corporations seeking to offset their carbon emissions. Through blockchain technology, we ensure transparency, traceability, and trust in the carbon credit system.

## System Architecture

The platform consists of two core smart contracts:

### 1. Carbon Credit Token (`carbon-credit-token.clar`)
Manages the lifecycle of tradeable carbon credit tokens. Each token represents a verified amount of CO₂ offset through renewable energy production. Features include:
- Minting of new carbon credits
- Token transfers between parties
- Balance tracking
- Token metadata management

### 2. Energy Production Verifier (`energy-production-verifier.clar`)
Validates renewable energy generation data from certified IoT sources before issuing carbon credits. This contract ensures:
- Verification of energy production data
- Integration with certified IoT data sources
- Automatic credit issuance upon verification
- Audit trail of all verifications

## How It Works

1. **Energy Production**: Renewable energy producers generate clean energy (solar, wind, hydro, etc.)
2. **Data Collection**: Certified IoT devices record energy production metrics
3. **Verification**: The Energy Production Verifier validates the production data
4. **Credit Issuance**: Upon verification, Carbon Credit Tokens are minted and awarded to the producer
5. **Trading**: Producers can hold or sell credits on the marketplace
6. **Offset**: Corporations purchase credits to offset their carbon emissions

## Benefits

- **Transparency**: All transactions and verifications recorded on blockchain
- **Trust**: Certified IoT sources and smart contract validation
- **Efficiency**: Automated credit issuance and trading
- **Accessibility**: Open marketplace for all participants
- **Sustainability**: Direct incentive for renewable energy production

## Technology Stack

- **Blockchain**: Stacks (Bitcoin-anchored)
- **Smart Contracts**: Clarity
- **Development**: Clarinet
- **Testing**: Vitest

## Project Structure

```
green-energy-credit-market/
├── contracts/
│   ├── carbon-credit-token.clar
│   └── energy-production-verifier.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd green-energy-credit-market

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local devnet
clarinet integrate
```

## Testing

The project includes comprehensive test suites for both contracts, ensuring:
- Correct token minting and transfers
- Proper verification logic
- Access control and security
- Edge case handling

## Deployment

Deployment configurations are available for:
- Devnet (local development)
- Testnet (testing environment)
- Mainnet (production)

Configuration files are located in the `settings/` directory.

## Contributing

We welcome contributions to improve the Green Energy Credit Market. Please ensure:
- All tests pass (`clarinet check`)
- Code follows Clarity best practices
- Documentation is updated

## License

This project is open source and available for use in promoting renewable energy adoption.

## Contact

For questions or collaboration opportunities, please open an issue in the repository.

---

**Building a sustainable future, one credit at a time.**
