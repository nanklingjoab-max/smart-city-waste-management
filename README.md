
A blockchain-based waste management solution that incentivizes citizens to participate in sustainable waste disposal and recycling activities through token rewards.

## Overview

This system provides a decentralized platform where citizens earn rewards for responsible waste management behaviors. The smart contract tracks recycling activities, verifies waste disposal, and distributes tokens to participants based on their contributions to environmental sustainability.

## Core Features

### Citizen Registration
- Citizens register with their wallet address to participate
- Each citizen receives a unique profile tracking their activities
- Registration includes basic information and waste management preferences

### Waste Submission Tracking
- Citizens submit waste disposal records
- Categories include: recyclable materials, organic waste, electronic waste, and general waste
- Each submission is verified and recorded on-chain
- Weight and type of waste are tracked for accurate reward calculation

### Token Reward System
- Citizens earn tokens based on the type and amount of waste submitted
- Different waste categories have different reward multipliers
- Bonus rewards for consistent participation
- Progressive rewards for reaching milestones

### Verification System
- Authorized verifiers confirm waste submissions
- Multi-level verification prevents fraud
- Verifiers receive compensation for their work

### Leaderboard and Statistics
- Track top contributors in the community
- View personal and community-wide statistics
- Monthly and yearly achievement tracking

### Redemption Options
- Convert earned tokens to STX
- Trade tokens within the ecosystem
- Use tokens for municipal services discounts

## Technical Details

### Data Structures
- **Citizen Profiles**: Store registration data, total waste submitted, tokens earned
- **Waste Submissions**: Record timestamp, weight, category, verification status
- **Verifier Registry**: Authorized addresses that can verify submissions
- **Reward Rates**: Configurable token amounts per kilogram for each waste type

### Access Control
- Contract owner can add/remove verifiers
- Only registered citizens can submit waste records
- Only authorized verifiers can approve submissions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
cd smart-city-waste-management
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Functions

### Public Functions
- `register-citizen`: Register as a participant
- `submit-waste`: Record a waste disposal activity
- `verify-submission`: Verify a pending submission (verifier only)
- `claim-rewards`: Transfer earned tokens to citizen wallet
- `get-citizen-stats`: View citizen statistics

### Read-Only Functions
- `get-citizen-info`: Retrieve citizen profile
- `get-submission-details`: View specific submission
- `get-total-waste-collected`: Community statistics
- `get-leaderboard`: Top contributors
- `calculate-reward`: Preview reward for submission

### Admin Functions
- `add-verifier`: Authorize new verifier
- `remove-verifier`: Revoke verifier access
- `update-reward-rate`: Modify token distribution rates
- `set-minimum-weight`: Configure minimum submission weight

## Waste Categories and Rewards

| Category | Base Rate (tokens/kg) | Description |
|----------|----------------------|-------------|
| Recyclable | 50 | Paper, plastic, glass, metal |
| Organic | 30 | Food waste, yard waste |
| Electronic | 100 | E-waste, batteries, electronics |
| Hazardous | 150 | Special handling required materials |

## Security Features

- Submission cooldown period prevents spam
- Maximum submission weight validation
- Verifier reputation tracking
- Emergency pause functionality
- Protected admin functions

## Future Enhancements

- Integration with IoT smart bins
- Mobile app for easy submission
- NFT badges for achievements
- Community challenges and competitions
- Partnership with local recycling facilities

## License

MIT License

## Contact

For questions and support, please open an issue in the repository.
