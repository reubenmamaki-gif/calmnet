
CalmNet is a decentralized mental health support platform that enables anonymized peer-to-peer connections while maintaining complete privacy and security through blockchain technology. The platform facilitates mental health support networks without compromising user identity or personal information.

## Features

### Core Functionality
- **Anonymous Peer Matching**: Connect with others facing similar challenges without revealing identity
- **Secure Support Sessions**: Create and join mental health support sessions
- **Privacy-First Design**: All interactions are pseudonymous with no personal data stored
- **Community Moderation**: Decentralized reporting and moderation system
- **Support Token System**: Earn and spend tokens for participating in support activities

### Smart Contract Components
- **User Registration**: Anonymous user profiles with unique identifiers
- **Session Management**: Create, join, and manage support sessions
- **Peer Matching**: Algorithm-based matching for compatible support partners
- **Token Economy**: Incentivize positive participation and support
- **Reputation System**: Build trust through verified support activities
- **Moderation Tools**: Community-driven content moderation

## Technical Architecture

### Blockchain Layer
- Built on Stacks blockchain using Clarity smart contracts
- Immutable record of support activities without personal data
- Decentralized governance for platform rules and updates

### Privacy Features
- Zero-knowledge proof concepts for identity verification
- Hash-based user identifiers
- Encrypted communication metadata
- No personal information stored on-chain

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone <repository-url>
cd calmnet
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Smart Contract Functions

### User Management
- `register-user`: Create anonymous user profile
- `update-preferences`: Set matching preferences
- `get-user-stats`: Retrieve user activity statistics

### Session Management
- `create-session`: Start new support session
- `join-session`: Join existing session
- `end-session`: Complete support session
- `rate-session`: Provide session feedback

### Token System
- `earn-tokens`: Reward positive participation
- `spend-tokens`: Use tokens for premium features
- `transfer-tokens`: Send tokens to other users

### Moderation
- `report-content`: Report inappropriate behavior
- `vote-moderation`: Participate in moderation decisions
- `resolve-report`: Handle moderation reports

## Privacy and Security

CalmNet prioritizes user privacy and mental health safety:

- **No Personal Data**: Only anonymous identifiers and activity metrics stored
- **Encrypted Communications**: All session data encrypted
- **Community Moderation**: Decentralized reporting system
- **Crisis Resources**: Built-in connections to professional mental health resources
- **Data Minimization**: Only essential data for platform functionality

## Contributing

We welcome contributions to improve mental health support accessibility. Please see our contributing guidelines and code of conduct.

## License

MIT License - see LICENSE file for details.

## Support Resources

If you're experiencing a mental health crisis, please contact:
- National Suicide Prevention Lifeline: 988
- Crisis Text Line: Text HOME to 741741
- International Association for Suicide Prevention: https://www.iasp.info/resources/Crisis_Centres/

## Disclaimer

CalmNet is a peer support platform and should not replace professional mental health care. Always consult qualified mental health professionals for clinical issues.