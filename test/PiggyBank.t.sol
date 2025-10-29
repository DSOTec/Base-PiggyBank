// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/PiggyBank.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title MockERC20
 * @dev Mock ERC20 token for testing
 */
contract MockERC20 is ERC20 {
    constructor() ERC20("Mock Token", "MOCK") {
        _mint(msg.sender, 1000000 * 10**18);
    }
    
    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

/**
 * @title PiggyBankTest
 * @dev Comprehensive test suite for PiggyBank contract
 */
contract PiggyBankTest is Test {
    PiggyBank public piggyBank;
    MockERC20 public mockToken;
    
    address public owner = address(1);
    address public user1 = address(2);
    address public user2 = address(3);
    
    uint256 constant CREATION_FEE = 0.001 ether;
    uint256 constant PENALTY_RATE = 2;
    
    // Receive function to accept ETH
    receive() external payable {}
    
    event BankCreated(uint256 indexed bankId, address indexed owner, string name);
    event Deposited(uint256 indexed bankId, address indexed token, uint256 amount, uint256 newBalance);
    event Withdrawn(uint256 indexed bankId, address indexed token, uint256 amount, uint256 penalty);
    event GoalSet(uint256 indexed bankId, uint256 goalAmount, uint256 lockUntil);
    event GoalAchieved(uint256 indexed bankId, uint256 goalAmount, uint256 achievedAt);
    event FundsTransferred(uint256 indexed fromBankId, uint256 indexed toBankId, address indexed token, uint256 amount);
    event MilestoneAchieved(uint256 indexed bankId, uint256 percentage, uint256 badgeId);
    
    function setUp() public {
        // Deploy contracts
        piggyBank = new PiggyBank();
        mockToken = new MockERC20();
        
        // Fund test accounts
        vm.deal(owner, 100 ether);
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);
        
        // Distribute mock tokens
        mockToken.mint(user1, 10000 * 10**18);
        mockToken.mint(user2, 10000 * 10**18);
    }
    
    // ============ Bank Creation Tests ============
    
    function testCreateBank() public {
        vm.startPrank(user1);
        
        vm.expectEmit(true, true, false, true);
        emit BankCreated(1, user1, "My Savings");
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        assertEq(bankId, 1, "Bank ID should be 1");
        
        (address bankOwner, string memory name, , , , , , , ) = piggyBank.getBankDetails(bankId);
        assertEq(bankOwner, user1, "Owner should be user1");
        assertEq(name, "My Savings", "Name should match");
        
        vm.stopPrank();
    }
    
    function testCreateBankInsufficientFee() public {
        vm.startPrank(user1);
        
        vm.expectRevert("Insufficient creation fee");
        piggyBank.createBank{value: 0.0001 ether}("My Savings");
        
        vm.stopPrank();
    }
    
    function testCreateMultipleBanks() public {
        vm.startPrank(user1);
        
        uint256 bankId1 = piggyBank.createBank{value: CREATION_FEE}("Savings 1");
        uint256 bankId2 = piggyBank.createBank{value: CREATION_FEE}("Savings 2");
        
        assertEq(bankId1, 1, "First bank ID should be 1");
        assertEq(bankId2, 2, "Second bank ID should be 2");
        
        uint256[] memory userBanks = piggyBank.getUserBanks(user1);
        assertEq(userBanks.length, 2, "User should have 2 banks");
        
        vm.stopPrank();
    }
    
    // ============ Deposit Tests ============
    
    function testDepositETH() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        vm.expectEmit(true, true, false, true);
        emit Deposited(bankId, address(0), 1 ether, 1 ether);
        
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        (, , uint256 ethBalance, , , , , , ) = piggyBank.getBankDetails(bankId);
        assertEq(ethBalance, 1 ether, "ETH balance should be 1 ether");
        
        vm.stopPrank();
    }
    
    function testDepositETHZeroAmount() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        vm.expectRevert("Must deposit something");
        piggyBank.depositETH{value: 0}(bankId);
        
        vm.stopPrank();
    }
    
    function testDepositToken() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        // Approve token transfer
        mockToken.approve(address(piggyBank), 100 * 10**18);
        
        vm.expectEmit(true, true, false, true);
        emit Deposited(bankId, address(mockToken), 100 * 10**18, 100 * 10**18);
        
        piggyBank.depositToken(bankId, address(mockToken), 100 * 10**18);
        
        uint256 tokenBalance = piggyBank.getTokenBalance(bankId, address(mockToken));
        assertEq(tokenBalance, 100 * 10**18, "Token balance should be 100");
        
        vm.stopPrank();
    }
    
    function testDepositOnlyOwner() public {
        vm.prank(user1);
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        vm.startPrank(user2);
        vm.expectRevert("Not bank owner");
        piggyBank.depositETH{value: 1 ether}(bankId);
        vm.stopPrank();
    }
    
    // ============ Withdrawal Tests ============
    
    function testWithdrawETH() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.depositETH{value: 5 ether}(bankId);
        
        uint256 balanceBefore = user1.balance;
        
        piggyBank.withdrawETH(bankId, 2 ether);
        
        uint256 balanceAfter = user1.balance;
        assertEq(balanceAfter - balanceBefore, 2 ether, "Should receive 2 ETH");
        
        (, , uint256 ethBalance, , , , , , ) = piggyBank.getBankDetails(bankId);
        assertEq(ethBalance, 3 ether, "Remaining balance should be 3 ETH");
        
        vm.stopPrank();
    }
    
    function testWithdrawETHWithPenalty() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.depositETH{value: 5 ether}(bankId);
        
        // Set goal and lock
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        uint256 balanceBefore = user1.balance;
        uint256 treasuryBefore = piggyBank.treasuryBalance();
        
        // Withdraw before lock expires and goal not reached
        piggyBank.withdrawETH(bankId, 2 ether);
        
        uint256 penalty = (2 ether * PENALTY_RATE) / 100;
        uint256 expectedReceived = 2 ether - penalty;
        
        uint256 balanceAfter = user1.balance;
        uint256 treasuryAfter = piggyBank.treasuryBalance();
        
        assertEq(balanceAfter - balanceBefore, expectedReceived, "Should receive amount minus penalty");
        assertEq(treasuryAfter - treasuryBefore, penalty, "Treasury should receive penalty");
        
        vm.stopPrank();
    }
    
    function testWithdrawToken() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        mockToken.approve(address(piggyBank), 100 * 10**18);
        piggyBank.depositToken(bankId, address(mockToken), 100 * 10**18);
        
        uint256 balanceBefore = mockToken.balanceOf(user1);
        
        piggyBank.withdrawToken(bankId, address(mockToken), 50 * 10**18);
        
        uint256 balanceAfter = mockToken.balanceOf(user1);
        assertEq(balanceAfter - balanceBefore, 50 * 10**18, "Should receive 50 tokens");
        
        vm.stopPrank();
    }
    
    function testWithdrawInsufficientBalance() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        vm.expectRevert("Insufficient balance");
        piggyBank.withdrawETH(bankId, 2 ether);
        
        vm.stopPrank();
    }
    
    // ============ Goal Setting Tests ============
    
    function testSetGoal() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        uint256 goalAmount = 10 ether;
        uint256 lockDuration = 30 days;
        
        vm.expectEmit(true, false, false, true);
        emit GoalSet(bankId, goalAmount, block.timestamp + lockDuration);
        
        piggyBank.setGoal(bankId, goalAmount, lockDuration);
        
        (, , , uint256 goal, uint256 lockUntil, bool isLocked, , , ) = piggyBank.getBankDetails(bankId);
        assertEq(goal, goalAmount, "Goal should be set");
        assertEq(lockUntil, block.timestamp + lockDuration, "Lock time should be set");
        assertTrue(isLocked, "Bank should be locked");
        
        vm.stopPrank();
    }
    
    function testExtendLock() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        uint256 lockBefore = block.timestamp + 30 days;
        
        piggyBank.extendLock(bankId, 15 days);
        
        (, , , , uint256 lockUntil, , , , ) = piggyBank.getBankDetails(bankId);
        assertEq(lockUntil, lockBefore + 15 days, "Lock should be extended");
        
        vm.stopPrank();
    }
    
    function testResetGoal() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        piggyBank.resetGoal(bankId);
        
        (, , , uint256 goal, uint256 lockUntil, bool isLocked, , , ) = piggyBank.getBankDetails(bankId);
        assertEq(goal, 0, "Goal should be reset");
        assertEq(lockUntil, 0, "Lock time should be reset");
        assertFalse(isLocked, "Bank should be unlocked");
        
        vm.stopPrank();
    }
    
    function testCanWithdrawWithoutPenalty() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.depositETH{value: 5 ether}(bankId);
        
        // No lock - should be able to withdraw
        assertTrue(piggyBank.canWithdrawWithoutPenalty(bankId), "Should be able to withdraw without penalty");
        
        // Set goal and lock
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        // Before lock expires and goal not reached
        assertFalse(piggyBank.canWithdrawWithoutPenalty(bankId), "Should have penalty");
        
        // Reach goal
        piggyBank.depositETH{value: 5 ether}(bankId);
        assertTrue(piggyBank.canWithdrawWithoutPenalty(bankId), "Should be able to withdraw after reaching goal");
        
        vm.stopPrank();
    }
    
    // ============ Transfer Tests ============
    
    function testTransferFunds() public {
        vm.prank(user1);
        uint256 bankId1 = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        uint256 bankId2 = piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        
        vm.startPrank(user1);
        piggyBank.depositETH{value: 5 ether}(bankId1);
        
        vm.expectEmit(true, true, true, true);
        emit FundsTransferred(bankId1, bankId2, address(0), 2 ether);
        
        piggyBank.transferFunds(bankId1, bankId2, address(0), 2 ether);
        
        (, , uint256 balance1, , , , , , ) = piggyBank.getBankDetails(bankId1);
        (, , uint256 balance2, , , , , , ) = piggyBank.getBankDetails(bankId2);
        
        assertEq(balance1, 3 ether, "Bank 1 should have 3 ETH");
        assertEq(balance2, 2 ether, "Bank 2 should have 2 ETH");
        
        vm.stopPrank();
    }
    
    function testTransferTokens() public {
        vm.prank(user1);
        uint256 bankId1 = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        uint256 bankId2 = piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        
        vm.startPrank(user1);
        mockToken.approve(address(piggyBank), 100 * 10**18);
        piggyBank.depositToken(bankId1, address(mockToken), 100 * 10**18);
        
        piggyBank.transferFunds(bankId1, bankId2, address(mockToken), 50 * 10**18);
        
        uint256 balance1 = piggyBank.getTokenBalance(bankId1, address(mockToken));
        uint256 balance2 = piggyBank.getTokenBalance(bankId2, address(mockToken));
        
        assertEq(balance1, 50 * 10**18, "Bank 1 should have 50 tokens");
        assertEq(balance2, 50 * 10**18, "Bank 2 should have 50 tokens");
        
        vm.stopPrank();
    }
    
    // ============ Milestone Tests ============
    
    function testMilestoneAchievement() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        // Deposit to reach 100% goal
        vm.expectEmit(true, false, false, false);
        emit MilestoneAchieved(bankId, 100, 1);
        
        piggyBank.depositETH{value: 10 ether}(bankId);
        
        // Check milestone
        PiggyBank.Milestone[] memory milestones = piggyBank.getMilestones(bankId);
        assertEq(milestones.length, 1, "Should have 1 milestone");
        assertEq(milestones[0].percentage, 100, "Milestone should be 100%");
        
        // Check NFT badge was minted
        assertEq(piggyBank.balanceOf(user1), 1, "User should have 1 badge NFT");
        
        vm.stopPrank();
    }
    
    function testMultipleMilestones() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        // Reach 100%
        piggyBank.depositETH{value: 10 ether}(bankId);
        
        // Reach 200%
        piggyBank.depositETH{value: 10 ether}(bankId);
        
        PiggyBank.Milestone[] memory milestones = piggyBank.getMilestones(bankId);
        assertEq(milestones.length, 2, "Should have 2 milestones");
        assertEq(milestones[1].percentage, 200, "Second milestone should be 200%");
        
        // Should have 2 badge NFTs
        assertEq(piggyBank.balanceOf(user1), 2, "User should have 2 badge NFTs");
        
        vm.stopPrank();
    }
    
    function testGetGoalProgress() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
        
        piggyBank.depositETH{value: 5 ether}(bankId);
        
        uint256 progress = piggyBank.getGoalProgress(bankId);
        assertEq(progress, 5000, "Progress should be 50% (5000 basis points)");
        
        vm.stopPrank();
    }
    
    // ============ Streak Tests ============
    
    function testSavingsStreak() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        // First deposit
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        (, , , , , , , uint256 weeklyStreak1, uint256 monthlyStreak1) = piggyBank.getBankDetails(bankId);
        assertEq(weeklyStreak1, 1, "Weekly streak should be 1");
        assertEq(monthlyStreak1, 1, "Monthly streak should be 1");
        
        // Second deposit within a week
        vm.warp(block.timestamp + 3 days);
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        (, , , , , , , uint256 weeklyStreak2, uint256 monthlyStreak2) = piggyBank.getBankDetails(bankId);
        assertEq(weeklyStreak2, 2, "Weekly streak should be 2");
        assertEq(monthlyStreak2, 2, "Monthly streak should be 2");
        
        vm.stopPrank();
    }
    
    function testStreakReset() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        // Wait more than a week
        vm.warp(block.timestamp + 8 days);
        piggyBank.depositETH{value: 1 ether}(bankId);
        
        (, , , , , , , uint256 weeklyStreak, ) = piggyBank.getBankDetails(bankId);
        assertEq(weeklyStreak, 1, "Weekly streak should reset to 1");
        
        vm.stopPrank();
    }
    
    // ============ Leaderboard Tests ============
    
    function testLeaderboard() public {
        // Create multiple banks with different deposit amounts
        vm.prank(user1);
        uint256 bank1 = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        uint256 bank2 = piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        
        vm.prank(user1);
        piggyBank.depositETH{value: 10 ether}(bank1);
        
        vm.prank(user2);
        piggyBank.depositETH{value: 5 ether}(bank2);
        
        (uint256[] memory bankIds, uint256[] memory amounts) = piggyBank.getLeaderboard();
        
        assertEq(bankIds.length, 2, "Leaderboard should have 2 entries");
        assertEq(bankIds[0], bank1, "Bank 1 should be first");
        assertEq(amounts[0], 10 ether, "Bank 1 amount should be 10 ETH");
        assertEq(bankIds[1], bank2, "Bank 2 should be second");
        assertEq(amounts[1], 5 ether, "Bank 2 amount should be 5 ETH");
    }
    
    // ============ Utility Tests ============
    
    function testRenameBank() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("Old Name");
        
        piggyBank.renameBank(bankId, "New Name");
        
        (, string memory name, , , , , , , ) = piggyBank.getBankDetails(bankId);
        assertEq(name, "New Name", "Name should be updated");
        
        vm.stopPrank();
    }
    
    function testGetUserBanks() public {
        vm.startPrank(user1);
        
        piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        piggyBank.createBank{value: CREATION_FEE}("Bank 3");
        
        uint256[] memory banks = piggyBank.getUserBanks(user1);
        assertEq(banks.length, 3, "User should have 3 banks");
        
        vm.stopPrank();
    }
    
    function testGetSupportedTokens() public {
        vm.startPrank(user1);
        
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("My Savings");
        
        mockToken.approve(address(piggyBank), 100 * 10**18);
        piggyBank.depositToken(bankId, address(mockToken), 100 * 10**18);
        
        address[] memory tokens = piggyBank.getSupportedTokens(bankId);
        assertEq(tokens.length, 1, "Should have 1 supported token");
        assertEq(tokens[0], address(mockToken), "Token should be mockToken");
        
        vm.stopPrank();
    }
    
    // ============ Treasury Tests ============
    
    function testWithdrawTreasury() public {
        // Create some banks to add to treasury
        vm.prank(user1);
        piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        
        uint256 treasuryBalance = piggyBank.treasuryBalance();
        assertTrue(treasuryBalance >= CREATION_FEE * 2, "Treasury should have fees");
        
        address contractOwner = piggyBank.owner();
        uint256 balanceBefore = contractOwner.balance;
        
        vm.prank(contractOwner);
        piggyBank.withdrawTreasury(treasuryBalance);
        
        uint256 balanceAfter = contractOwner.balance;
        assertEq(balanceAfter - balanceBefore, treasuryBalance, "Owner should receive treasury funds");
        assertEq(piggyBank.treasuryBalance(), 0, "Treasury should be empty");
    }
    
    function testWithdrawTreasuryOnlyOwner() public {
        vm.prank(user1);
        piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user1);
        vm.expectRevert();
        piggyBank.withdrawTreasury(CREATION_FEE);
    }
    
    // ============ Access Control Tests ============
    
    function testOnlyOwnerCanWithdraw() public {
        vm.prank(user1);
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user1);
        piggyBank.depositETH{value: 5 ether}(bankId);
        
        vm.prank(user2);
        vm.expectRevert("Not bank owner");
        piggyBank.withdrawETH(bankId, 1 ether);
    }
    
    function testOnlyOwnerCanSetGoal() public {
        vm.prank(user1);
        uint256 bankId = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        vm.expectRevert("Not bank owner");
        piggyBank.setGoal(bankId, 10 ether, 30 days);
    }
    
    function testOnlyOwnerCanTransfer() public {
        vm.prank(user1);
        uint256 bankId1 = piggyBank.createBank{value: CREATION_FEE}("Bank 1");
        
        vm.prank(user2);
        uint256 bankId2 = piggyBank.createBank{value: CREATION_FEE}("Bank 2");
        
        vm.prank(user1);
        piggyBank.depositETH{value: 5 ether}(bankId1);
        
        vm.prank(user2);
        vm.expectRevert("Not bank owner");
        piggyBank.transferFunds(bankId1, bankId2, address(0), 1 ether);
    }
    
    // ============ Edge Cases ============
    
    function testBankDoesNotExist() public {
        vm.prank(user1);
        vm.expectRevert("Bank does not exist");
        piggyBank.depositETH{value: 1 ether}(999);
    }
    
    function testReceiveETH() public {
        uint256 treasuryBefore = piggyBank.treasuryBalance();
        
        (bool success, ) = address(piggyBank).call{value: 1 ether}("");
        assertTrue(success, "Should accept ETH");
        
        uint256 treasuryAfter = piggyBank.treasuryBalance();
        assertEq(treasuryAfter - treasuryBefore, 1 ether, "Treasury should receive ETH");
    }
}
