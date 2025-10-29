# 🚀 PiggyBank Quick Start Guide

## Installation & Setup (5 minutes)

```bash
# 1. Navigate to project
cd piggybank

# 2. Install dependencies (already done)
forge install

# 3. Build the contract
forge build

# 4. Run tests
forge test

# 5. Run tests with gas report
forge test --gas-report
```

## Basic Usage Examples

### 1. Create Your First PiggyBank

```solidity
// Cost: 0.001 ETH
uint256 myBankId = piggyBank.createBank{value: 0.001 ether}("Emergency Fund");
```

### 2. Deposit ETH

```solidity
// Deposit 1 ETH
piggyBank.depositETH{value: 1 ether}(myBankId);
```

### 3. Deposit Tokens (e.g., USDT)

```solidity
// Approve first
IERC20(usdtAddress).approve(address(piggyBank), 100 * 10**6); // 100 USDT

// Then deposit
piggyBank.depositToken(myBankId, usdtAddress, 100 * 10**6);
```

### 4. Set a Savings Goal

```solidity
// Goal: Save 10 ETH in 90 days
piggyBank.setGoal(myBankId, 10 ether, 90 days);
```

### 5. Check Your Progress

```solidity
// Get progress (returns basis points: 10000 = 100%)
uint256 progress = piggyBank.getGoalProgress(myBankId);
// If you have 5 ETH saved: progress = 5000 (50%)

// Check if you can withdraw without penalty
bool canWithdraw = piggyBank.canWithdrawWithoutPenalty(myBankId);
```

### 6. Withdraw Funds

```solidity
// Withdraw 2 ETH
piggyBank.withdrawETH(myBankId, 2 ether);

// Withdraw tokens
piggyBank.withdrawToken(myBankId, usdtAddress, 50 * 10**6);
```

### 7. Send Gift to Friend

```solidity
// Transfer 1 ETH to friend's PiggyBank
piggyBank.transferFunds(myBankId, friendBankId, address(0), 1 ether);

// Transfer tokens
piggyBank.transferFunds(myBankId, friendBankId, usdtAddress, 100 * 10**6);
```

### 8. View Your Stats

```solidity
// Get all your banks
uint256[] memory myBanks = piggyBank.getUserBanks(msg.sender);

// Get bank details
(
    address owner,
    string memory name,
    uint256 ethBalance,
    uint256 goalAmount,
    uint256 lockUntil,
    bool isLocked,
    uint256 depositCount,
    uint256 weeklyStreak,
    uint256 monthlyStreak
) = piggyBank.getBankDetails(myBankId);

// View milestones
Milestone[] memory achievements = piggyBank.getMilestones(myBankId);

// Check leaderboard
(uint256[] memory topBanks, uint256[] memory amounts) = piggyBank.getLeaderboard();
```

## Common Scenarios

### Scenario 1: Emergency Fund (No Lock)
```solidity
// Create bank
uint256 bankId = piggyBank.createBank{value: 0.001 ether}("Emergency Fund");

// Deposit regularly
piggyBank.depositETH{value: 0.5 ether}(bankId);

// Withdraw anytime without penalty (no goal set)
piggyBank.withdrawETH(bankId, 0.2 ether);
```

### Scenario 2: Vacation Savings (With Goal & Lock)
```solidity
// Create bank
uint256 bankId = piggyBank.createBank{value: 0.001 ether}("Vacation 2026");

// Set goal: 5 ETH in 6 months
piggyBank.setGoal(bankId, 5 ether, 180 days);

// Deposit monthly
piggyBank.depositETH{value: 1 ether}(bankId);

// Early withdrawal = 2% penalty
// After 180 days OR reaching 5 ETH = no penalty
```

### Scenario 3: Multi-Token Savings
```solidity
// Create bank
uint256 bankId = piggyBank.createBank{value: 0.001 ether}("Diversified Savings");

// Deposit ETH
piggyBank.depositETH{value: 2 ether}(bankId);

// Deposit USDT
IERC20(usdt).approve(address(piggyBank), 1000 * 10**6);
piggyBank.depositToken(bankId, usdt, 1000 * 10**6);

// Deposit DAI
IERC20(dai).approve(address(piggyBank), 500 * 10**18);
piggyBank.depositToken(bankId, dai, 500 * 10**18);

// View all supported tokens
address[] memory tokens = piggyBank.getSupportedTokens(bankId);
```

### Scenario 4: Family Savings Pool
```solidity
// Parent creates bank
uint256 familyBank = piggyBank.createBank{value: 0.001 ether}("Family Savings");

// Child creates their bank
uint256 childBank = piggyBank.createBank{value: 0.001 ether}("My Savings");

// Child transfers to family pool
piggyBank.transferFunds(childBank, familyBank, address(0), 0.5 ether);
```

## Deployment

### Local Testing (Anvil)

```bash
# Terminal 1: Start local node
anvil

# Terminal 2: Deploy
forge script script/PiggyBank.s.sol:PiggyBankScript \
  --rpc-url http://localhost:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

### Testnet (Sepolia)

```bash
# Set environment variables
export PRIVATE_KEY=your_private_key
export SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/your_key
export ETHERSCAN_API_KEY=your_etherscan_key

# Deploy and verify
forge script script/PiggyBank.s.sol:PiggyBankScript \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## Interacting with Deployed Contract (Cast)

```bash
# Set contract address
CONTRACT=0x...

# Create bank
cast send $CONTRACT "createBank(string)" "My Savings" \
  --value 0.001ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL

# Deposit ETH
cast send $CONTRACT "depositETH(uint256)" 1 \
  --value 1ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL

# Get bank details
cast call $CONTRACT "getBankDetails(uint256)" 1 --rpc-url $RPC_URL

# Check balance
cast call $CONTRACT "getUserBanks(address)" $YOUR_ADDRESS --rpc-url $RPC_URL
```

## Fee Structure

| Action | Cost | Notes |
|--------|------|-------|
| Create Bank | 0.001 ETH | One-time fee |
| Deposit | Gas only | Free |
| Withdraw (normal) | Gas only | Free |
| Withdraw (early) | 2% penalty | Only if locked & goal not met |
| Transfer | Gas only | Free |
| View functions | Free | No gas cost |

## Tips & Best Practices

1. **Set Realistic Goals**: Make sure your goal amount and lock period are achievable
2. **Build Streaks**: Deposit regularly to maintain weekly/monthly streaks
3. **Earn Badges**: Reach 100%, 200%, 300% of your goal for NFT badges
4. **Use Multiple Banks**: Create separate banks for different savings goals
5. **Check Before Withdrawing**: Use `canWithdrawWithoutPenalty()` to avoid penalties
6. **Diversify**: Save in both ETH and stablecoins for balance
7. **Gift Wisely**: Use transfers to help family members reach their goals

## Troubleshooting

### "Insufficient creation fee"
- Ensure you send at least 0.001 ETH when creating a bank

### "Not bank owner"
- You can only interact with banks you created

### "Insufficient balance"
- Check your bank balance before withdrawing

### "Must deposit something"
- Deposit amount must be greater than 0

### Token deposits failing
- Make sure to approve the PiggyBank contract first
- Check token decimals (USDT uses 6, most use 18)

## Next Steps

1. ✅ Read the full [README.md](README.md) for detailed documentation
2. ✅ Review [FEATURES.md](FEATURES.md) for complete feature list
3. ✅ Check the [test file](test/PiggyBank.t.sol) for more examples
4. ✅ Deploy to testnet and experiment
5. ✅ Consider getting a security audit before mainnet deployment

---

**Happy Saving! 🐷💰**
