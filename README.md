# 🐷 PiggyBank Smart Contract

A comprehensive decentralized savings platform built on Ethereum that allows users to save ETH and ERC20 tokens with advanced features like savings goals, lock mechanisms, milestone rewards, and gamification.

## 🚀 Live on Base Mainnet

**Contract Address:** `0xACF56AC1Daca4ca167F1Cf856Fd609Fcc0666074`

**Verified Contract:** [View on Basescan](https://basescan.org/address/0xacf56ac1daca4ca167f1cf856fd609fcc0666074) ✅

**Deployment Details:**
- Network: Base Mainnet (Chain ID: 8453)
- Block: 37002044
- Transaction: [0x087827a77c9f155fae45afef7ae91b99338acf837a5a7dfc36c31926b190f6e0](https://basescan.org/tx/0x087827a77c9f155fae45afef7ae91b99338acf837a5a7dfc36c31926b190f6e0)

## 🌟 Features

### Core Functionality
- **Multi-Bank System**: Each user can create multiple PiggyBanks with unique names
- **Dual Asset Support**: Save in ETH or any ERC20 token (USDT, DAI, USDC, etc.)
- **Ownership & Access Control**: Each PiggyBank is owned and controlled by its creator
- **Creation Fee**: Small fee (0.001 ETH) to create a new PiggyBank, goes to platform treasury

### Savings Goals & Locks
- **Goal Setting**: Set target amounts and lock periods for your savings
- **Lock Mechanism**: Funds are locked until the time period expires or goal is reached
- **Flexible Management**: Extend lock periods or reset goals at any time
- **Penalty System**: 2% penalty for early withdrawals (before lock expires and goal not reached)

### Gamification Features
- **Savings Streaks**: Track weekly and monthly deposit consistency
- **Milestone Badges**: Earn NFT badges when reaching 100%, 200%, 300%, 500%, and 1000% of your goal
- **Leaderboard**: Top 10 savers ranked by total deposits
- **Achievement Tracking**: View all milestones and badges earned

### Transfer & Gifting
- **Inter-Bank Transfers**: Send funds from one PiggyBank to another
- **Gift Functionality**: Transfer savings to friends or family members' PiggyBanks
- **Multi-Token Support**: Transfer both ETH and ERC20 tokens

### Security & Optimization
- **Reentrancy Protection**: Uses OpenZeppelin's ReentrancyGuard
- **Access Modifiers**: Strict owner-only functions
- **Gas Optimized**: Efficient storage patterns and minimal loops
- **Solidity 0.8.20+**: Built-in overflow protection

## 📋 Contract Architecture

```
PiggyBank.sol
├── Inherits: ERC721, ReentrancyGuard, Ownable
├── Core Structs
│   ├── Bank: Main savings data structure
│   └── Milestone: Achievement tracking
├── Key Functions
│   ├── createBank(): Create new PiggyBank
│   ├── depositETH() / depositToken(): Add funds
│   ├── withdrawETH() / withdrawToken(): Remove funds
│   ├── setGoal() / extendLock() / resetGoal(): Manage goals
│   ├── transferFunds(): Send between banks
│   └── renameBank(): Update bank name
└── View Functions
    ├── getBankDetails(): Get bank information
    ├── getGoalProgress(): Check goal completion
    ├── getMilestones(): View achievements
    └── getLeaderboard(): See top savers
```

## 🚀 Getting Started

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Node.js and npm (for OpenZeppelin contracts)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd piggybank
```

2. Install dependencies:
```bash
forge install OpenZeppelin/openzeppelin-contracts
```

3. Build the project:
```bash
forge build
```

### Running Tests

Run the comprehensive test suite:
```bash
forge test
```

Run tests with gas reporting:
```bash
forge test --gas-report
```

Run specific test:
```bash
forge test --match-test testDepositETH
```

Run tests with verbosity:
```bash
forge test -vvv
```

## 📖 Usage Examples

### Creating a PiggyBank

```solidity
// Create a new PiggyBank
uint256 bankId = piggyBank.createBank{value: 0.001 ether}("My Emergency Fund");
```

### Depositing Funds

```solidity
// Deposit ETH
piggyBank.depositETH{value: 1 ether}(bankId);

// Deposit ERC20 tokens
IERC20(tokenAddress).approve(address(piggyBank), amount);
piggyBank.depositToken(bankId, tokenAddress, amount);
```

### Setting a Savings Goal

```solidity
// Set goal of 10 ETH with 90-day lock
piggyBank.setGoal(bankId, 10 ether, 90 days);
```

### Withdrawing Funds

```solidity
// Withdraw ETH (penalty applies if locked and goal not reached)
piggyBank.withdrawETH(bankId, 2 ether);

// Withdraw tokens
piggyBank.withdrawToken(bankId, tokenAddress, amount);
```

### Transferring Between Banks

```solidity
// Send 1 ETH from your bank to another user's bank
piggyBank.transferFunds(fromBankId, toBankId, address(0), 1 ether);

// Send tokens
piggyBank.transferFunds(fromBankId, toBankId, tokenAddress, amount);
```

### Checking Progress

```solidity
// Get goal progress (returns basis points, 10000 = 100%)
uint256 progress = piggyBank.getGoalProgress(bankId);

// Check if can withdraw without penalty
bool canWithdraw = piggyBank.canWithdrawWithoutPenalty(bankId);

// Get all milestones achieved
Milestone[] memory milestones = piggyBank.getMilestones(bankId);
```

## 🎮 Gamification Details

### Savings Streaks
- **Weekly Streak**: Increments when deposits are made within 7 days of last deposit
- **Monthly Streak**: Increments when deposits are made within 30 days of last deposit
- Streaks reset if deposit window is missed

### Milestone Badges (NFTs)
Earn ERC721 NFT badges at these milestones:
- 🥉 **100%**: Goal achieved!
- 🥈 **200%**: Double your goal
- 🥇 **300%**: Triple threat
- 💎 **500%**: Diamond saver
- 🏆 **1000%**: Legendary saver

### Leaderboard
- Tracks top 10 savers by total deposited amount
- Updates automatically with each deposit
- View with `getLeaderboard()` function

## 🔒 Security Features

1. **Reentrancy Protection**: All state-changing functions use `nonReentrant` modifier
2. **Access Control**: Owner-only functions with `onlyBankOwner` modifier
3. **Input Validation**: Comprehensive checks on all parameters
4. **Safe Token Transfers**: Uses OpenZeppelin's IERC20 interface
5. **Overflow Protection**: Solidity 0.8.20+ built-in checks

## 💰 Fee Structure

- **Creation Fee**: 0.001 ETH per PiggyBank
- **Early Withdrawal Penalty**: 2% of withdrawal amount (only if locked and goal not reached)
- **Platform Treasury**: All fees collected in contract treasury
- **Treasury Withdrawal**: Only contract owner can withdraw treasury funds

## 📊 Gas Optimization Techniques

1. **Packed Storage**: Efficient struct packing
2. **Minimal Loops**: Leaderboard limited to top 10
3. **Event Emission**: Off-chain indexing for historical data
4. **View Functions**: Gas-free data retrieval
5. **Batch Operations**: Support for multiple token types per bank

## 🧪 Testing

The test suite includes:
- ✅ Bank creation and management
- ✅ ETH and ERC20 deposits/withdrawals
- ✅ Goal setting and lock mechanisms
- ✅ Penalty calculations
- ✅ Inter-bank transfers
- ✅ Milestone achievements
- ✅ Streak tracking
- ✅ Leaderboard updates
- ✅ Access control
- ✅ Edge cases and error handling

## 🚢 Deployment

### ✅ Deployed on Base Mainnet

The PiggyBank contract is already deployed and verified on Base Mainnet:
- **Address:** `0xACF56AC1Daca4ca167F1Cf856Fd609Fcc0666074`
- **Network:** Base Mainnet (Chain ID: 8453)
- **Status:** Verified ✅

### Deploy to Other Networks

#### Local Deployment (Anvil)

1. Start local node:
```bash
anvil
```

2. Deploy contract:
```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank --rpc-url http://localhost:8545 --broadcast
```

#### Base Mainnet (Already Deployed)

See `DEPLOYMENT.md` for complete deployment guide.

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --chain 8453
```

#### Other Networks

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $YOUR_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## 📝 Contract Addresses

| Network | Address | Explorer |
|---------|---------|----------|
| **Base Mainnet** | `0xACF56AC1Daca4ca167F1Cf856Fd609Fcc0666074` | [Basescan](https://basescan.org/address/0xacf56ac1daca4ca167f1cf856fd609fcc0666074) ✅ |
| Ethereum Mainnet | TBD | [Etherscan](https://etherscan.io) |
| Sepolia Testnet | TBD | [Sepolia Etherscan](https://sepolia.etherscan.io) |
| Polygon | TBD | [PolygonScan](https://polygonscan.com) |

## 🛠️ Development

### Format Code
```bash
forge fmt
```

### Generate Gas Snapshots
```bash
forge snapshot
```

### View Coverage
```bash
forge coverage
```

### Interact with Contract (Cast)
```bash
# Set the deployed contract address
CONTRACT_ADDRESS=0xACF56AC1Daca4ca167F1Cf856Fd609Fcc0666074
RPC_URL=https://mainnet.base.org

# Get bank details
cast call $CONTRACT_ADDRESS "getBankDetails(uint256)" 1 --rpc-url $RPC_URL

# Create bank (on Base Mainnet)
cast send $CONTRACT_ADDRESS "createBank(string)" "My Savings" \
  --value 0.001ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL
```

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## ⚠️ Disclaimer

This smart contract is provided as-is for educational and development purposes. Always conduct thorough audits before deploying to mainnet. The authors are not responsible for any losses incurred through the use of this contract.

## 🔗 Resources

- [Foundry Documentation](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [Ethereum Development](https://ethereum.org/en/developers/)

## 📧 Contact

For questions, suggestions, or issues, please open an issue on GitHub or contact the development team.

---

Built with ❤️ using Foundry and OpenZeppelin
