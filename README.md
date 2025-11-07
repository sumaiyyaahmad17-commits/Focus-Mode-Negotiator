# Focus-Mode-Negotiator

A smart contract system designed to help users negotiate with their future selves for protected focus time. The system creates time-based focus contracts with built-in escape mechanisms and automated boundary enforcement.

## Overview

Focus-Mode-Negotiator addresses the challenge of maintaining deep work sessions in an interruption-driven world. By creating blockchain-enforced focus contracts, users commit to dedicated work periods while maintaining safety valves for genuine emergencies.

## Features

### Soft Contracts
- **Flexible Commitments**: Create reversible focus contracts ranging from 25 to 50 minutes
- **Escape Hatches**: Built-in mechanisms to exit contracts when absolutely necessary
- **Progressive Penalties**: Discourages frivolous exits while allowing genuine emergencies
- **Contract History**: Track your focus commitment patterns over time

### Boundary Enforcer
- **Communication Management**: Temporarily route notifications and pings
- **Auto-Reply System**: Set automatic responses during focus periods
- **Status Broadcasting**: Let your network know you're in deep work mode
- **Flexible Duration**: Configure boundaries for different work session lengths

## Smart Contracts

### 1. soft-contracts.clar
Manages the creation, tracking, and completion of focus time contracts. Handles penalties for early exits and rewards for successful completion.

**Key Functions:**
- `create-contract`: Establish a new focus period commitment
- `break-contract`: Exit a contract early (with penalty)
- `complete-contract`: Successfully finish a focus session
- `get-contract-status`: Query current contract state

### 2. boundary-enforcer.clar
Handles communication boundaries during focus periods, including notification routing and auto-reply configuration.

**Key Functions:**
- `activate-boundaries`: Enable focus mode protections
- `deactivate-boundaries`: Disable protections after session ends
- `set-auto-reply`: Configure automated responses
- `get-boundary-status`: Check current protection state

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for contract deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/sumaiyyaahmad17-commits/Focus-Mode-Negotiator.git

# Navigate to project directory
cd Focus-Mode-Negotiator

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Usage Example

```clarity
;; Create a 25-minute focus contract
(contract-call? .soft-contracts create-contract u25)

;; Activate communication boundaries
(contract-call? .boundary-enforcer activate-boundaries u25 "In deep work. Will respond after.")

;; Complete the contract
(contract-call? .soft-contracts complete-contract)

;; Deactivate boundaries
(contract-call? .boundary-enforcer deactivate-boundaries)
```

## Architecture

The system consists of two independent contracts that work in tandem:
- **soft-contracts**: Core contract management and commitment tracking
- **boundary-enforcer**: External communication management

Both contracts operate independently with no cross-contract calls, ensuring modularity and simplicity.

## Configuration

Contract parameters can be adjusted in `Clarinet.toml`:
- Minimum/maximum contract duration
- Penalty amounts for early exits
- Reward structures for completion
- Boundary enforcement rules

## Development

```bash
# Add new contract
clarinet contract new <contract-name>

# Check syntax
clarinet check

# Run test suite
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Testing

Comprehensive test coverage includes:
- Contract creation and validation
- Early exit penalty calculation
- Successful completion rewards
- Boundary activation/deactivation
- Edge cases and error handling

## Contributing

Contributions are welcome! Please ensure:
- All contracts pass `clarinet check`
- Tests cover new functionality
- Code follows Clarity best practices
- Documentation is updated

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or suggestions:
- Open an issue on GitHub
- Contact: [Project maintainer]

## Acknowledgments

Built with Clarinet and Clarity for the Stacks blockchain ecosystem.
