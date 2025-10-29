// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/PiggyBank.sol";

/**
 * @title PiggyBankScript
 * @dev Deployment script for PiggyBank contract
 */
contract PiggyBankScript is Script {
    function run() external {
        // Get deployer private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy PiggyBank contract
        PiggyBank piggyBank = new PiggyBank();
        
        console.log("PiggyBank deployed at:", address(piggyBank));
        console.log("Deployer address:", vm.addr(deployerPrivateKey));
        console.log("Contract owner:", piggyBank.owner());
        
        // Stop broadcasting
        vm.stopBroadcast();
    }
}
