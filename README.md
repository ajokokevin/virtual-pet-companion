# Virtual Pet Companion

A gamified app where users take care of AI pets that adapt to their lifestyle habits

## Overview

The Virtual Pet Companion is a blockchain-based application that gamifies healthy lifestyle habits through the care of AI pets. Users interact with their virtual pets, which respond dynamically to their real-world activities and habits. The system rewards users for maintaining healthy behaviors like walking, exercising, and maintaining consistent routines.

## Smart Contracts

### 1. Pet Behavior Engine (`pet-behavior-engine.clar`)
This contract manages the core pet simulation logic:
- **Pet States**: Tracks happiness, hunger, energy, and health levels
- **Behavior Simulation**: Processes user interactions and updates pet status
- **Adaptive Responses**: Pet reactions change based on user's lifestyle patterns
- **Evolution System**: Pets develop unique personalities over time

### 2. Reward System (`reward-system.clar`)
This contract handles the gamification and incentive mechanics:
- **Activity Tracking**: Records healthy habits and lifestyle activities
- **Reward Distribution**: Issues tokens/points for positive behaviors
- **Achievement System**: Unlocks milestones and special rewards
- **Streak Bonuses**: Provides multipliers for consistent healthy habits

## Features

- **Dynamic Pet Personalities**: Each pet develops unique traits based on owner's habits
- **Health Gamification**: Transform boring health routines into engaging pet care
- **Blockchain Rewards**: Earn verifiable tokens for maintaining healthy lifestyles
- **Social Elements**: Share pet progress and compete with friends
- **Real-world Integration**: Connect with fitness trackers and health apps

## Architecture

The system uses two main smart contracts deployed on the Stacks blockchain:

1. **Pet Behavior Engine**: Core pet simulation and interaction logic
2. **Reward System**: Handles incentives, achievements, and token distribution

Both contracts are designed to work independently while maintaining data consistency through well-defined interfaces.

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contracts**: Clarity
- **Development**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation
1. Clone this repository
2. Install dependencies: `npm install`
3. Check contracts: `clarinet check`
4. Run tests: `npm test`

### Deployment
1. Configure your deployment settings in `settings/`
2. Use Clarinet to deploy to testnet/mainnet
3. Verify contracts on Stacks Explorer

## Contract Functions

### Pet Behavior Engine
- `create-pet`: Initialize a new virtual pet
- `feed-pet`: Feed the pet to maintain health
- `play-with-pet`: Interact and increase happiness
- `get-pet-status`: Retrieve current pet state
- `update-behavior`: Process lifestyle data and update pet

### Reward System
- `log-activity`: Record a healthy habit or activity
- `claim-rewards`: Collect earned tokens/points
- `check-achievements`: View unlocked milestones
- `get-user-stats`: Retrieve user's activity summary

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions and support, please open an issue in the GitHub repository.