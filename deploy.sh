#!/bin/bash

# PiggyBank Base Mainnet Deployment Script
# This script deploys the PiggyBank contract to Base Mainnet with verification

set -e  # Exit on error

echo "=========================================="
echo "PiggyBank Base Mainnet Deployment"
echo "=========================================="
echo ""

# Load environment variables
if [ -f .env.local ]; then
    source .env.local
    echo "✅ Environment variables loaded from .env.local"
else
    echo "❌ Error: .env.local file not found"
    echo "Please create .env.local with your credentials"
    exit 1
fi

# Verify required variables
if [ -z "$PRIVATE_KEY" ] || [ -z "$BASE_MAINNET_RPC" ] || [ -z "$ETHERSCAN_API_KEY" ]; then
    echo "❌ Error: Missing required environment variables"
    echo "Required: PRIVATE_KEY, BASE_MAINNET_RPC, ETHERSCAN_API_KEY"
    exit 1
fi

echo "✅ Environment variables verified"
echo ""

# Get deployer address
DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)
echo "Deployer address: $DEPLOYER"

# Check balance
BALANCE=$(cast balance $DEPLOYER --rpc-url $BASE_MAINNET_RPC)
echo "Deployer balance: $BALANCE wei"
echo ""

# Confirm deployment
read -p "Deploy to Base Mainnet? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    echo "Deployment cancelled"
    exit 0
fi

echo ""
echo "=========================================="
echo "Starting deployment..."
echo "=========================================="
echo ""

# Deploy with verification
forge script script/DeployPiggyBank.s.sol:DeployPiggyBank \
  --rpc-url $BASE_MAINNET_RPC \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --chain 8453 \
  -vvvv

echo ""
echo "=========================================="
echo "Deployment complete!"
echo "=========================================="
echo ""
echo "Check your deployment on Basescan:"
echo "https://basescan.org/address/YOUR_CONTRACT_ADDRESS"
echo ""
