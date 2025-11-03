# Language Learning Loop Player

## Overview

Language Learning Loop Player is a blockchain-based smart contract system designed to gamify and track language learning progress. The system rewards learners for consistent practice while monitoring their engagement patterns and retention rates.

## Description

Repeats 'I'm learning' in 8 languages, vocab not included. This project implements a decentralized approach to tracking language learning metrics through two core smart contracts that measure learner commitment and knowledge retention.

## Smart Contracts

### 1. duo-owl-avoidance-score
This contract tracks and scores users' ability to maintain consistent learning habits by measuring how effectively they respond to and complete daily learning reminders.

**Key Features:**
- Tracks daily engagement streaks
- Calculates avoidance scores based on missed reminders
- Rewards consistent learners with achievement tokens
- Maintains historical engagement data

### 2. flashcard-evaporation-rate
This contract models vocabulary retention by analyzing how quickly learned words and phrases are forgotten over time, particularly focusing on verb retention after 48-hour periods.

**Key Features:**
- Monitors vocabulary retention rates
- Tracks verb learning effectiveness
- Calculates evaporation rates for different word types
- Provides analytics on optimal review timing

## Technology Stack

- **Clarity**: Smart contract language for Stacks blockchain
- **Clarinet**: Development toolchain for testing and deployment
- **Stacks Blockchain**: Layer-1 blockchain for Bitcoin

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Language-Learning-Loop-Player

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Development

### Project Structure
```
├── contracts/
│   ├── duo-owl-avoidance-score.clar
│   └── flashcard-evaporation-rate.clar
├── tests/
├── settings/
├── Clarinet.toml
└── package.json
```

### Testing
Run the test suite to verify contract functionality:
```bash
clarinet test
```

### Deployment
Deploy contracts to devnet/testnet/mainnet using Clarinet:
```bash
clarinet deploy
```

## Use Cases

- **Language Learners**: Track progress and stay motivated through blockchain-verified achievements
- **Educational Platforms**: Integrate transparent progress tracking
- **Researchers**: Analyze learning patterns and retention statistics
- **Gamification**: Create reward systems based on verifiable on-chain data

## Contributing

Contributions are welcome! Please follow standard Git workflow:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - see LICENSE file for details

## Contact

For questions and support, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarinet and the Stacks ecosystem tools.
