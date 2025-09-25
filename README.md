# thriftchain

**Revolutionizing traditional savings circles with blockchain technology on the Stacks blockchain.**

## 🌟 Overview

ThriftChain is a decentralized application that digitizes the traditional African savings system known as Ajo, Esusu, or rotating savings and credit associations (ROSCAs). Built on the Stacks blockchain, ThriftChain leverages Bitcoin's security while providing smart contract functionality through Clarity.

### What is Ajo/Esusu?

Ajo (Yoruba) or Esusu is a traditional savings scheme where a group of people contribute a fixed amount regularly, and each member takes turns receiving the total collection. ThriftChain brings this time-tested financial system to the blockchain, eliminating trust issues and enabling global participation.

## 🚀 Current Features (v1.0.0)

### 1. Rotational Contribution Engine ✅
- **Multiple Rotation Models**: Support for fixed rotation, randomized rotation, and bid-based payout systems
- **Fair Distribution**: Prevents bias through algorithmic rotation selection
- **Skip Round Feature**: Members can temporarily pause with a fee-based re-entry system
- **Bid-Based Early Access**: Users can bid for early payouts at a discount

## 🛠 Technical Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet v3.5.0
- **Testing**: Clarinet Testing Framework

## 📋 Prerequisites

Before running ThriftChain, ensure you have:

1. **Clarinet v3.5.0** or later installed
2. **Node.js** v16+ for SDK integration
3. **Stacks Wallet** for interactions

### Installing Clarinet

```bash
# Using Homebrew (macOS)
brew install clarinet

# Using Winget (Windows)
winget install hirosystems.clarinet

# Or download pre-built binaries from:
# https://github.com/hirosystems/clarinet/releases/tag/v3.5.0
```

### Update Clarinet Projects
```bash
npm install @hirosystems/clarinet-sdk@latest @stacks/transactions@latest
```

## 🏗 Project Structure

```
thriftchain/
├── contracts/
│   └── thrift-chain.clar          # Main smart contract
├── tests/
│   └── thrift-chain_test.ts       # Test files
├── settings/
│   └── Devnet.toml               # Network configurations
├── Clarinet.toml                 # Project configuration
└── README.md                     # This file
```

## 🎯 Smart Contract Functions

### Core Functions

#### `create-group`
Creates a new thrift group with customizable parameters.
```clarity
(create-group contribution-amount max-members rotation-type skip-fee)
```

#### `join-group`
Allows users to join an existing group.
```clarity
(join-group group-id)
```

#### `contribute`
Members make their periodic contributions.
```clarity
(contribute group-id amount)
```

#### `process-payout`
Processes payout to the current round's recipient.
```clarity
(process-payout group-id)
```

#### `skip-round`
Allows members to skip a round by paying a fee.
```clarity
(skip-round group-id)
```

#### `place-bid`
For bid-based rotation, members can bid for early access.
```clarity
(place-bid group-id discount-rate)
```

### Read-Only Functions

- `get-group-info`: Retrieve group details
- `get-member-info`: Get member-specific information
- `get-contribution-status`: Check contribution status
- `calculate-payout-amount`: Calculate expected payout

## 🧪 Testing

Run the test suite using Clarinet:

```bash
# Run all tests
clarinet test

# Run specific test
clarinet test --filter test-create-group

# Run tests with coverage
clarinet test --coverage
```

## 🚀 Local Development

1. **Initialize Project**
```bash
clarinet new thriftchain
cd thriftchain
```

2. **Start Local Devnet**
```bash
clarinet devnet start
```

3. **Deploy Contract**
```bash
clarinet deploy --devnet
```

4. **Interactive Console**
```bash
clarinet console
```

## 📊 Usage Examples

### Creating a Group
```clarity
;; Create a group with 1000 STX contribution, max 10 members, fixed rotation
(contract-call? .thrift-chain create-group u1000000 u10 "fixed" u50000)
```

### Joining a Group
```clarity
;; Join group with ID 1
(contract-call? .thrift-chain join-group u1)
```

### Making Contributions
```clarity
;; Contribute 1000 STX to group 1
(contract-call? .thrift-chain contribute u1 u1000000)
```

## 🛡 Security Features

- **Access Control**: Only group members can participate
- **Input Validation**: All inputs are validated for correctness
- **STX Transfer Safety**: Uses built-in STX transfer functions
- **State Consistency**: Atomic operations ensure data integrity

## 🔧 Configuration

### Group Settings
- **Contribution Amount**: Fixed STX amount per round
- **Max Members**: Between 3-50 members per group
- **Rotation Types**: 
  - `fixed`: Sequential payout based on join order
  - `random`: Randomized recipient selection
  - `bid`: Auction-based early access system
- **Skip Fee**: Penalty for missing rounds

## 🚨 Error Handling

The contract includes comprehensive error handling:

- `ERR-NOT-AUTHORIZED (u100)`: Unauthorized access
- `ERR-INVALID-AMOUNT (u101)`: Invalid contribution amount
- `ERR-GROUP-NOT-FOUND (u103)`: Group doesn't exist
- `ERR-GROUP-FULL (u105)`: Maximum members reached
- `ERR-ALREADY-CONTRIBUTED (u107)`: Duplicate contribution

## 📈 Future Roadmap

### Planned Features
1. **Group Wallets (Advanced)** - Multi-signature support
2. **Default Handling** - Automated collateralization
3. **NFT Identity Tokens** - Soulbound reputation tokens
4. **Mobile Integration** - USSD/WhatsApp support
5. **Community DAO** - Decentralized governance
6. **Privacy Features** - Zero-knowledge proofs
7. **Cross-border Support** - Multi-currency groups
8. **Gamification** - Streak rewards and achievements

## 🤝 Contributing

We welcome contributions! Please:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

- **Documentation**: [Stacks Documentation](https://docs.stacks.co)
- **Clarinet Docs**: [Clarinet Documentation](https://docs.hiro.so/tools/clarinet)
- **Community**: Join our Discord/Telegram for support

## 🙏 Acknowledgments

- Traditional Ajo/Esusu communities for inspiring this digital transformation
- Stacks/Hiro team for providing the blockchain infrastructure
- Open source contributors making blockchain accessible

---

**Built with ❤️ for financial inclusion and economic empowerment**
