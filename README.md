# OKR Goalpost Autoshifter

A blockchain-based system for dynamic OKR (Objectives and Key Results) management that realigns KPIs mid-quarter to maintain perpetual 'stretch' targets.

## Overview

The OKR Goalpost Autoshifter is a smart contract system built on the Stacks blockchain using Clarity. It provides automated mechanisms to manage organizational objectives, key performance indicators (KPIs), and success criteria through transparent, immutable smart contracts.

## Description

Realigns KPIs mid-quarter to maintain perpetual 'stretch' goals while providing a transparent audit trail of all metric adjustments and success criteria modifications.

## Core Features

### 1. Metric Relabeling System
- Renames failure metrics as 'learning leading indicators'
- Maintains historical record of all metric name changes
- Provides semantic reinterpretation of performance data
- Enables narrative flexibility around goal achievement

### 2. Success Criteria Phase Changer
- Subtly slides targets into Q+1 (next quarter)
- Maintains appearance of continuous progress
- Tracks phase transitions with full audit trail
- Ensures goals remain perpetually "stretch" targets

## Smart Contracts

### metric-relabeler.clar
Manages the relabeling of metrics and KPIs with the following capabilities:
- Create and track metrics with original names
- Relabel metrics with alternative interpretations
- Query metric history and relabeling records
- Owner-controlled metric management

### success-criteria-phase-changer.clar
Handles the dynamic adjustment of success criteria timelines:
- Define success criteria with target quarters
- Phase shift criteria to future quarters
- Track all phase transitions
- Maintain transparency while allowing flexibility

## Technical Architecture

### Blockchain: Stacks
### Language: Clarity
### Storage: On-chain data maps
### Access Control: Owner-based permissions

## Use Cases

1. **Agile OKR Management**: Dynamically adjust objectives as business conditions evolve
2. **Learning Culture**: Reframe underperformance as learning opportunities
3. **Strategic Flexibility**: Maintain alignment while adapting to market changes
4. **Transparent Governance**: All changes recorded on-chain for full audit trail

## Contract Interactions

Both contracts operate independently without cross-contract calls or trait dependencies, ensuring:
- Simplified deployment and testing
- Reduced gas costs
- Clear separation of concerns
- Easier maintenance and upgrades

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/maryoyilonye1030-netizen/OKR-Goalpost-Autoshifter.git

# Navigate to project directory
cd OKR-Goalpost-Autoshifter

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet for testing
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Functions

### metric-relabeler
- `create-metric`: Register a new metric with original name
- `relabel-metric`: Apply new semantic label to existing metric
- `get-metric-info`: Retrieve current metric information
- `get-relabel-history`: View all relabeling events for a metric

### success-criteria-phase-changer
- `create-criteria`: Define new success criteria with target quarter
- `phase-shift-criteria`: Move criteria to future quarter
- `get-criteria-info`: Query current criteria state
- `get-phase-history`: View all phase transitions

## Security Considerations

- Owner-only functions protected by `tx-sender` validation
- Read-only functions for transparent querying
- Immutable audit trails for all modifications
- No external dependencies or cross-contract risks

## Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Check syntax
clarinet check

# Run specific test
clarinet test <test-file>

# Console for interactive testing
clarinet console
```

## Testing

The project includes comprehensive test suites for both contracts covering:
- Metric creation and relabeling scenarios
- Success criteria phase shifting logic
- Access control validation
- Error handling and edge cases

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit changes (`git commit -am 'Add new feature'`)
4. Push to branch (`git push origin feature/improvement`)
5. Open a Pull Request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Acknowledgments

Built with [Clarinet](https://docs.hiro.so/clarinet) and the Stacks blockchain ecosystem.

## Roadmap

- [ ] Multi-signature approval for critical metric changes
- [ ] Integration with external data sources
- [ ] Dashboard UI for metric visualization
- [ ] Advanced analytics and reporting features
- [ ] DAO governance for metric definitions

## Disclaimer

This system is designed for transparent organizational goal management. All modifications are recorded on-chain and auditable by stakeholders.
