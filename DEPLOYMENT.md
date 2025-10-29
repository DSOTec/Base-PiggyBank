# 🚀 Base Mainnet Deployment Guide

## Network Information

| Parameter | Value |
|-----------|-------|
| **Network** | Base Mainnet |
| **Chain ID** | 8453 |
| **RPC URL** | https://mainnet.base.org |
| **Explorer** | https://basescan.org |
| **Currency** | ETH |

## Prerequisites

- ✅ Foundry installed
- ✅ Private key with ETH on Base Mainnet for gas fees
- ✅ Basescan API key for verification

## Environment Setup

### 1. Load Environment Variables

The `.env.local` file has been created with your credentials:

```bash
# Load environment variables
source .env.local

# Or export manually
export PRIVATE_KEY=52da1a8f113238137b9d833aad19f0873f0b2db86b2b78671729a75eac0f0e15
export BASE_MAINNET_RPC=https://mainnet.base.org
export ETHERSCAN_API_KEY=5S3S87TT6C3PK5U37M1P8N5QJAEDQWA7IA
```

### 2. Verify Configuration

```bash
# Check Foundry configuration
forge config

# Verify RPC connection
cast chain-id --rpc-url $BASE_MAINNET_RPC

# Check deployer balance
cast balance $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $BASE_MAINNET_RPC
```

## Deployment Steps

### Step 1: Compile Contract

```bash
forge build
```

Expected output:
```
[⠊] Compiling...
[⠊] Compiling 44 files with Solc 0.8.24
[⠢] Solc 0.8.24 finished
Compiler run successful
```

### Step 2: Simulate Deployment (Dry Run)

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY
```

This will simulate the deployment without broadcasting.

### Step 3: Deploy to Base Mainnet

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --chain 8453
```

**Alternative with named RPC endpoint:**

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url base-mainnet \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --chain 8453
```

### Step 4: Verify Deployment

After deployment, you'll see output like:

```
===========================================
Deployment Successful!
===========================================
PiggyBank deployed at: 0x...
Contract owner: 0x...
Creation fee: 1000000000000000
Penalty rate: 2 %
===========================================
```

Save the contract address for future reference.

## Manual Verification (If Needed)

If automatic verification fails, verify manually:

```bash
forge verify-contract \
  --chain 8453 \
  --compiler-version v0.8.24+commit.e11b9ed9 \
  DEPLOYED_CONTRACT_ADDRESS \
  src/PiggyBank.sol:PiggyBank \
  $ETHERSCAN_API_KEY
```

Replace `DEPLOYED_CONTRACT_ADDRESS` with your actual contract address.

## Post-Deployment Verification

### 1. Check Contract on Basescan

Visit: `https://basescan.org/address/DEPLOYED_CONTRACT_ADDRESS`

Verify:
- ✅ Contract is verified (green checkmark)
- ✅ Source code is visible
- ✅ Contract name is "PiggyBank"

### 2. Test Contract Functions

```bash
# Set contract address
CONTRACT=0x... # Your deployed contract address

# Get creation fee
cast call $CONTRACT "CREATION_FEE()(uint256)" --rpc-url $BASE_MAINNET_RPC

# Get penalty rate
cast call $CONTRACT "PENALTY_RATE()(uint256)" --rpc-url $BASE_MAINNET_RPC

# Get contract owner
cast call $CONTRACT "owner()(address)" --rpc-url $BASE_MAINNET_RPC
```

### 3. Create a Test Bank

```bash
# Create a bank (costs 0.001 ETH + gas)
cast send $CONTRACT \
  "createBank(string)" "Test Bank" \
  --value 0.001ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $BASE_MAINNET_RPC
```

### 4. Verify Transaction

Check the transaction on Basescan to ensure it was successful.

## Gas Optimization Tips

### Estimate Gas Before Deployment

```bash
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --gas-estimate
```

### Set Gas Price (Optional)

```bash
# Check current gas price
cast gas-price --rpc-url $BASE_MAINNET_RPC

# Deploy with custom gas price (in gwei)
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --chain 8453 \
  --gas-price 1000000000  # 1 gwei
```

## Troubleshooting

### Issue: "Insufficient funds for gas"

**Solution**: Ensure your deployer address has enough ETH on Base Mainnet.

```bash
# Check balance
cast balance $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $BASE_MAINNET_RPC
```

### Issue: "Verification failed"

**Solution**: Verify manually using the command above, or wait a few minutes and try again.

### Issue: "Nonce too low"

**Solution**: Clear pending transactions or specify nonce manually:

```bash
# Get current nonce
cast nonce $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $BASE_MAINNET_RPC

# Deploy with specific nonce
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --nonce YOUR_NONCE
```

### Issue: "RPC connection failed"

**Solution**: Check RPC URL and network connectivity:

```bash
# Test RPC connection
curl -X POST $BASE_MAINNET_RPC \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}'
```

## Deployment Checklist

Before deploying to mainnet:

- [ ] ✅ Contract compiled successfully
- [ ] ✅ All tests passing (33/33)
- [ ] ✅ Environment variables set correctly
- [ ] ✅ Deployer has sufficient ETH for gas
- [ ] ✅ RPC connection tested
- [ ] ✅ Dry run completed successfully
- [ ] ⚠️ **Security audit completed** (recommended)
- [ ] ⚠️ **Testnet deployment tested** (recommended)

## Security Reminders

⚠️ **IMPORTANT SECURITY NOTES:**

1. **Never commit `.env.local`** to version control
2. **Rotate private keys** after deployment if exposed
3. **Use hardware wallet** for production deployments
4. **Test on testnet first** (Base Sepolia)
5. **Get security audit** before mainnet deployment
6. **Monitor contract** after deployment

## Cost Estimates

| Item | Estimated Cost |
|------|----------------|
| **Deployment Gas** | ~3.5M gas (~0.0035 ETH at 1 gwei) |
| **Verification** | Free |
| **Total** | ~0.0035 ETH + current gas price |

*Actual costs depend on current gas prices on Base Mainnet.*

## Next Steps After Deployment

1. **Update Documentation**
   - Add contract address to README.md
   - Update FEATURES.md with deployment info

2. **Set Up Monitoring**
   - Add contract to Basescan watchlist
   - Set up event monitoring

3. **Test Functionality**
   - Create test banks
   - Test deposits and withdrawals
   - Verify milestone badges

4. **Community Announcement**
   - Share contract address
   - Provide usage instructions
   - Set up support channels

## Useful Commands Reference

```bash
# Get contract info
cast call $CONTRACT "owner()(address)" --rpc-url $BASE_MAINNET_RPC
cast call $CONTRACT "treasuryBalance()(uint256)" --rpc-url $BASE_MAINNET_RPC

# Create bank
cast send $CONTRACT "createBank(string)" "My Bank" \
  --value 0.001ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $BASE_MAINNET_RPC

# Deposit ETH
cast send $CONTRACT "depositETH(uint256)" 1 \
  --value 1ether \
  --private-key $PRIVATE_KEY \
  --rpc-url $BASE_MAINNET_RPC

# Get bank details
cast call $CONTRACT "getBankDetails(uint256)" 1 --rpc-url $BASE_MAINNET_RPC

# Get user banks
cast call $CONTRACT "getUserBanks(address)" YOUR_ADDRESS --rpc-url $BASE_MAINNET_RPC
```

## Support & Resources

- **Base Docs**: https://docs.base.org
- **Basescan**: https://basescan.org
- **Foundry Book**: https://book.getfoundry.sh
- **Base Discord**: https://discord.gg/buildonbase

---

**Ready to deploy!** 🚀

Run the deployment command when you're ready to go live on Base Mainnet.
