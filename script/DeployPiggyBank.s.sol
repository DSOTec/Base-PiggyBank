// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/PiggyBank.sol";

/**
 * @title DeployPiggyBank
 * @dev Deployment script for PiggyBank contract on Base Mainnet
 */
contract DeployPiggyBank is Script {
    function run() external {
        // Get deployer private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("===========================================");
        console.log("Deploying PiggyBank to Base Mainnet");
        console.log("===========================================");
        console.log("Deployer address:", deployer);
        console.log("Chain ID:", block.chainid);
        console.log("RPC URL:", vm.envString("BASE_MAINNET_RPC"));
        console.log("===========================================");
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy PiggyBank contract
        PiggyBank piggyBank = new PiggyBank();
        
        console.log("");
        console.log("===========================================");
        console.log("Deployment Successful!");
        console.log("===========================================");
        console.log("PiggyBank deployed at:", address(piggyBank));
        console.log("Contract owner:", piggyBank.owner());
        console.log("Creation fee:", piggyBank.CREATION_FEE());
        console.log("Penalty rate:", piggyBank.PENALTY_RATE(), "%");
        console.log("===========================================");
        console.log("");
        console.log("Next steps:");
        console.log("1. Verify contract on Basescan");
        console.log("2. Test contract functionality");
        console.log("3. Update documentation with contract address");
        console.log("===========================================");
        
        // Stop broadcasting
        vm.stopBroadcast();
    }
}
