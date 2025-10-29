// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title PiggyBank
 * @dev A comprehensive savings contract with goals, locks, penalties, and gamification features
 * @notice Allows users to save ETH or ERC20 tokens with goal tracking and milestone rewards
 */
contract PiggyBank is ERC721, ReentrancyGuard, Ownable {
    
    // ============ Constants ============
    uint256 public constant PENALTY_RATE = 2; // 2% penalty for early withdrawal
    uint256 public constant CREATION_FEE = 0.001 ether; // Fee to create a PiggyBank
    uint256 public constant WEEKLY_STREAK_PERIOD = 7 days;
    uint256 public constant MONTHLY_STREAK_PERIOD = 30 days;
    
    // ============ Structs ============
    
    /// @notice Represents a single PiggyBank instance
    struct Bank {
        address owner;
        string name;
        uint256 ethBalance;
        mapping(address => uint256) tokenBalances; // ERC20 token address => balance
        uint256 goalAmount;
        uint256 lockUntil;
        bool isLocked;
        uint256 createdAt;
        uint256 lastDepositTime;
        uint256 depositCount;
        uint256 weeklyStreak;
        uint256 monthlyStreak;
        uint256 totalDeposited;
        uint256 totalWithdrawn;
    }
    
    /// @notice Milestone achievement data
    struct Milestone {
        uint256 percentage; // 100 = 100%, 200 = 200%, etc.
        uint256 achievedAt;
    }
    
    // ============ State Variables ============
    
    uint256 private _nextBankId = 1;
    uint256 private _nextBadgeId = 1;
    
    // Mapping from bank ID to Bank data
    mapping(uint256 => Bank) private _banks;
    
    // Mapping from user address to their bank IDs
    mapping(address => uint256[]) private _userBanks;
    
    // Mapping from bank ID to supported token addresses
    mapping(uint256 => address[]) private _supportedTokens;
    
    // Mapping from bank ID to milestones achieved
    mapping(uint256 => Milestone[]) private _milestones;
    
    // Mapping from badge ID to bank ID (for NFT badges)
    mapping(uint256 => uint256) private _badgeToBankId;
    
    // Mapping from badge ID to milestone percentage
    mapping(uint256 => uint256) private _badgeMilestone;
    
    // Treasury for penalty fees
    uint256 public treasuryBalance;
    
    // Leaderboard tracking (top 10 savers by total deposited)
    uint256[] private _leaderboardBankIds;
    
    // ============ Events ============
    
    event BankCreated(uint256 indexed bankId, address indexed owner, string name);
    event Deposited(uint256 indexed bankId, address indexed token, uint256 amount, uint256 newBalance);
    event Withdrawn(uint256 indexed bankId, address indexed token, uint256 amount, uint256 penalty);
    event GoalSet(uint256 indexed bankId, uint256 goalAmount, uint256 lockUntil);
    event GoalAchieved(uint256 indexed bankId, uint256 goalAmount, uint256 achievedAt);
    event FundsTransferred(uint256 indexed fromBankId, uint256 indexed toBankId, address indexed token, uint256 amount);
    event StreakUpdated(uint256 indexed bankId, uint256 weeklyStreak, uint256 monthlyStreak);
    event MilestoneAchieved(uint256 indexed bankId, uint256 percentage, uint256 badgeId);
    event BankRenamed(uint256 indexed bankId, string newName);
    event TreasuryWithdrawn(address indexed to, uint256 amount);
    
    // ============ Modifiers ============
    
    modifier onlyBankOwner(uint256 bankId) {
        require(_banks[bankId].owner == msg.sender, "Not bank owner");
        _;
    }
    
    modifier bankExists(uint256 bankId) {
        require(_banks[bankId].owner != address(0), "Bank does not exist");
        _;
    }
    
    // ============ Constructor ============
    
    constructor() ERC721("PiggyBank Milestone Badge", "PBMB") Ownable(msg.sender) {}
    
    // ============ External Functions ============
    
    /**
     * @notice Creates a new PiggyBank for the caller
     * @param name The name for the PiggyBank
     * @return bankId The ID of the newly created PiggyBank
     */
    function createBank(string calldata name) external payable returns (uint256) {
        require(msg.value >= CREATION_FEE, "Insufficient creation fee");
        
        uint256 bankId = _nextBankId++;
        Bank storage bank = _banks[bankId];
        
        bank.owner = msg.sender;
        bank.name = name;
        bank.createdAt = block.timestamp;
        bank.isLocked = false;
        
        _userBanks[msg.sender].push(bankId);
        
        // Add excess fee to treasury
        treasuryBalance += msg.value;
        
        emit BankCreated(bankId, msg.sender, name);
        
        return bankId;
    }
    
    /**
     * @notice Deposits ETH into a PiggyBank
     * @param bankId The ID of the PiggyBank
     */
    function depositETH(uint256 bankId) external payable bankExists(bankId) onlyBankOwner(bankId) nonReentrant {
        require(msg.value > 0, "Must deposit something");
        
        Bank storage bank = _banks[bankId];
        bank.ethBalance += msg.value;
        bank.totalDeposited += msg.value;
        bank.depositCount++;
        
        _updateStreak(bankId);
        _checkAndAwardMilestone(bankId);
        _updateLeaderboard(bankId);
        
        emit Deposited(bankId, address(0), msg.value, bank.ethBalance);
    }
    
    /**
     * @notice Deposits ERC20 tokens into a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param token The address of the ERC20 token
     * @param amount The amount to deposit
     */
    function depositToken(uint256 bankId, address token, uint256 amount) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
        nonReentrant 
    {
        require(amount > 0, "Must deposit something");
        require(token != address(0), "Invalid token address");
        
        Bank storage bank = _banks[bankId];
        
        // Transfer tokens from user to contract
        require(IERC20(token).transferFrom(msg.sender, address(this), amount), "Token transfer failed");
        
        // Update balance
        if (bank.tokenBalances[token] == 0) {
            _supportedTokens[bankId].push(token);
        }
        bank.tokenBalances[token] += amount;
        bank.depositCount++;
        
        _updateStreak(bankId);
        
        emit Deposited(bankId, token, amount, bank.tokenBalances[token]);
    }
    
    /**
     * @notice Withdraws ETH from a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param amount The amount to withdraw
     */
    function withdrawETH(uint256 bankId, uint256 amount) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
        nonReentrant 
    {
        Bank storage bank = _banks[bankId];
        require(bank.ethBalance >= amount, "Insufficient balance");
        require(amount > 0, "Must withdraw something");
        
        uint256 penalty = 0;
        
        // Check if withdrawal is early (before lock period)
        if (bank.isLocked && block.timestamp < bank.lockUntil) {
            // Check if goal is reached
            if (bank.ethBalance < bank.goalAmount) {
                penalty = (amount * PENALTY_RATE) / 100;
                treasuryBalance += penalty;
            }
        }
        
        uint256 withdrawAmount = amount - penalty;
        bank.ethBalance -= amount;
        bank.totalWithdrawn += amount;
        
        // Transfer ETH to owner
        (bool success, ) = msg.sender.call{value: withdrawAmount}("");
        require(success, "ETH transfer failed");
        
        emit Withdrawn(bankId, address(0), withdrawAmount, penalty);
    }
    
    /**
     * @notice Withdraws ERC20 tokens from a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param token The address of the ERC20 token
     * @param amount The amount to withdraw
     */
    function withdrawToken(uint256 bankId, address token, uint256 amount) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
        nonReentrant 
    {
        Bank storage bank = _banks[bankId];
        require(bank.tokenBalances[token] >= amount, "Insufficient token balance");
        require(amount > 0, "Must withdraw something");
        
        uint256 penalty = 0;
        
        // Check if withdrawal is early (before lock period)
        if (bank.isLocked && block.timestamp < bank.lockUntil) {
            penalty = (amount * PENALTY_RATE) / 100;
            // Penalty stays in contract as treasury (in tokens)
        }
        
        uint256 withdrawAmount = amount - penalty;
        bank.tokenBalances[token] -= amount;
        
        // Transfer tokens to owner
        require(IERC20(token).transfer(msg.sender, withdrawAmount), "Token transfer failed");
        
        emit Withdrawn(bankId, token, withdrawAmount, penalty);
    }
    
    /**
     * @notice Sets a savings goal and lock period for a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param goalAmount The target amount to save (in wei for ETH)
     * @param lockDuration The duration to lock the funds (in seconds)
     */
    function setGoal(uint256 bankId, uint256 goalAmount, uint256 lockDuration) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
    {
        require(goalAmount > 0, "Goal must be positive");
        
        Bank storage bank = _banks[bankId];
        bank.goalAmount = goalAmount;
        bank.lockUntil = block.timestamp + lockDuration;
        bank.isLocked = true;
        
        emit GoalSet(bankId, goalAmount, bank.lockUntil);
    }
    
    /**
     * @notice Extends the lock period of a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param additionalDuration Additional time to add to lock period (in seconds)
     */
    function extendLock(uint256 bankId, uint256 additionalDuration) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
    {
        Bank storage bank = _banks[bankId];
        require(bank.isLocked, "Bank is not locked");
        
        bank.lockUntil += additionalDuration;
        
        emit GoalSet(bankId, bank.goalAmount, bank.lockUntil);
    }
    
    /**
     * @notice Resets the goal and unlocks the PiggyBank
     * @param bankId The ID of the PiggyBank
     */
    function resetGoal(uint256 bankId) external bankExists(bankId) onlyBankOwner(bankId) {
        Bank storage bank = _banks[bankId];
        
        bank.goalAmount = 0;
        bank.lockUntil = 0;
        bank.isLocked = false;
        
        emit GoalSet(bankId, 0, 0);
    }
    
    /**
     * @notice Transfers funds from one PiggyBank to another
     * @param fromBankId The source PiggyBank ID
     * @param toBankId The destination PiggyBank ID
     * @param token The token address (address(0) for ETH)
     * @param amount The amount to transfer
     */
    function transferFunds(uint256 fromBankId, uint256 toBankId, address token, uint256 amount) 
        external 
        bankExists(fromBankId) 
        bankExists(toBankId) 
        onlyBankOwner(fromBankId) 
        nonReentrant 
    {
        require(amount > 0, "Must transfer something");
        
        Bank storage fromBank = _banks[fromBankId];
        Bank storage toBank = _banks[toBankId];
        
        if (token == address(0)) {
            // Transfer ETH
            require(fromBank.ethBalance >= amount, "Insufficient ETH balance");
            fromBank.ethBalance -= amount;
            toBank.ethBalance += amount;
            toBank.totalDeposited += amount;
        } else {
            // Transfer ERC20 token
            require(fromBank.tokenBalances[token] >= amount, "Insufficient token balance");
            fromBank.tokenBalances[token] -= amount;
            
            if (toBank.tokenBalances[token] == 0) {
                _supportedTokens[toBankId].push(token);
            }
            toBank.tokenBalances[token] += amount;
        }
        
        toBank.depositCount++;
        _updateStreak(toBankId);
        _checkAndAwardMilestone(toBankId);
        _updateLeaderboard(toBankId);
        
        emit FundsTransferred(fromBankId, toBankId, token, amount);
    }
    
    /**
     * @notice Renames a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param newName The new name
     */
    function renameBank(uint256 bankId, string calldata newName) 
        external 
        bankExists(bankId) 
        onlyBankOwner(bankId) 
    {
        _banks[bankId].name = newName;
        emit BankRenamed(bankId, newName);
    }
    
    /**
     * @notice Allows contract owner to withdraw treasury funds
     * @param amount The amount to withdraw
     */
    function withdrawTreasury(uint256 amount) external onlyOwner nonReentrant {
        require(amount <= treasuryBalance, "Insufficient treasury balance");
        
        treasuryBalance -= amount;
        
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Treasury withdrawal failed");
        
        emit TreasuryWithdrawn(msg.sender, amount);
    }
    
    // ============ View Functions ============
    
    /**
     * @notice Gets the details of a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @return owner The owner address
     * @return name The name of the bank
     * @return ethBalance The ETH balance
     * @return goalAmount The savings goal
     * @return lockUntil The lock expiration timestamp
     * @return isLocked Whether the bank is locked
     * @return depositCount Total number of deposits
     * @return weeklyStreak Current weekly deposit streak
     * @return monthlyStreak Current monthly deposit streak
     */
    function getBankDetails(uint256 bankId) 
        external 
        view 
        bankExists(bankId) 
        returns (
            address owner,
            string memory name,
            uint256 ethBalance,
            uint256 goalAmount,
            uint256 lockUntil,
            bool isLocked,
            uint256 depositCount,
            uint256 weeklyStreak,
            uint256 monthlyStreak
        ) 
    {
        Bank storage bank = _banks[bankId];
        return (
            bank.owner,
            bank.name,
            bank.ethBalance,
            bank.goalAmount,
            bank.lockUntil,
            bank.isLocked,
            bank.depositCount,
            bank.weeklyStreak,
            bank.monthlyStreak
        );
    }
    
    /**
     * @notice Gets the token balance for a specific token in a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @param token The token address
     * @return balance The token balance
     */
    function getTokenBalance(uint256 bankId, address token) 
        external 
        view 
        bankExists(bankId) 
        returns (uint256) 
    {
        return _banks[bankId].tokenBalances[token];
    }
    
    /**
     * @notice Gets all supported tokens for a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @return tokens Array of token addresses
     */
    function getSupportedTokens(uint256 bankId) 
        external 
        view 
        bankExists(bankId) 
        returns (address[] memory) 
    {
        return _supportedTokens[bankId];
    }
    
    /**
     * @notice Gets all PiggyBank IDs owned by a user
     * @param user The user address
     * @return bankIds Array of bank IDs
     */
    function getUserBanks(address user) external view returns (uint256[] memory) {
        return _userBanks[user];
    }
    
    /**
     * @notice Gets all milestones achieved by a PiggyBank
     * @param bankId The ID of the PiggyBank
     * @return milestones Array of milestones
     */
    function getMilestones(uint256 bankId) 
        external 
        view 
        bankExists(bankId) 
        returns (Milestone[] memory) 
    {
        return _milestones[bankId];
    }
    
    /**
     * @notice Gets the current progress towards the goal
     * @param bankId The ID of the PiggyBank
     * @return percentage The percentage of goal achieved (scaled by 100)
     */
    function getGoalProgress(uint256 bankId) 
        external 
        view 
        bankExists(bankId) 
        returns (uint256 percentage) 
    {
        Bank storage bank = _banks[bankId];
        if (bank.goalAmount == 0) return 0;
        return (bank.ethBalance * 10000) / bank.goalAmount; // Returns basis points (10000 = 100%)
    }
    
    /**
     * @notice Checks if a bank can withdraw without penalty
     * @param bankId The ID of the PiggyBank
     * @return canWithdraw True if withdrawal is penalty-free
     */
    function canWithdrawWithoutPenalty(uint256 bankId) 
        external 
        view 
        bankExists(bankId) 
        returns (bool) 
    {
        Bank storage bank = _banks[bankId];
        
        if (!bank.isLocked) return true;
        if (block.timestamp >= bank.lockUntil) return true;
        if (bank.ethBalance >= bank.goalAmount) return true;
        
        return false;
    }
    
    /**
     * @notice Gets the top savers (leaderboard)
     * @return bankIds Array of top bank IDs
     * @return amounts Array of total deposited amounts
     */
    function getLeaderboard() external view returns (uint256[] memory bankIds, uint256[] memory amounts) {
        uint256 length = _leaderboardBankIds.length > 10 ? 10 : _leaderboardBankIds.length;
        bankIds = new uint256[](length);
        amounts = new uint256[](length);
        
        for (uint256 i = 0; i < length; i++) {
            bankIds[i] = _leaderboardBankIds[i];
            amounts[i] = _banks[_leaderboardBankIds[i]].totalDeposited;
        }
        
        return (bankIds, amounts);
    }
    
    /**
     * @notice Gets badge information
     * @param badgeId The badge token ID
     * @return bankId The associated bank ID
     * @return milestone The milestone percentage
     */
    function getBadgeInfo(uint256 badgeId) external view returns (uint256 bankId, uint256 milestone) {
        return (_badgeToBankId[badgeId], _badgeMilestone[badgeId]);
    }
    
    // ============ Internal Functions ============
    
    /**
     * @dev Updates the savings streak for a bank
     * @param bankId The ID of the PiggyBank
     */
    function _updateStreak(uint256 bankId) internal {
        Bank storage bank = _banks[bankId];
        
        uint256 timeSinceLastDeposit = block.timestamp - bank.lastDepositTime;
        
        // Update weekly streak
        if (timeSinceLastDeposit <= WEEKLY_STREAK_PERIOD) {
            bank.weeklyStreak++;
        } else {
            bank.weeklyStreak = 1;
        }
        
        // Update monthly streak
        if (timeSinceLastDeposit <= MONTHLY_STREAK_PERIOD) {
            bank.monthlyStreak++;
        } else {
            bank.monthlyStreak = 1;
        }
        
        bank.lastDepositTime = block.timestamp;
        
        emit StreakUpdated(bankId, bank.weeklyStreak, bank.monthlyStreak);
    }
    
    /**
     * @dev Checks and awards milestone badges
     * @param bankId The ID of the PiggyBank
     */
    function _checkAndAwardMilestone(uint256 bankId) internal {
        Bank storage bank = _banks[bankId];
        
        if (bank.goalAmount == 0) return;
        
        uint256 currentPercentage = (bank.ethBalance * 100) / bank.goalAmount;
        
        // Check for milestone achievements (100%, 200%, 300%, etc.)
        uint256[] memory milestoneThresholds = new uint256[](5);
        milestoneThresholds[0] = 100;
        milestoneThresholds[1] = 200;
        milestoneThresholds[2] = 300;
        milestoneThresholds[3] = 500;
        milestoneThresholds[4] = 1000;
        
        for (uint256 i = 0; i < milestoneThresholds.length; i++) {
            uint256 threshold = milestoneThresholds[i];
            
            if (currentPercentage >= threshold && !_hasMilestone(bankId, threshold)) {
                // Award milestone
                _milestones[bankId].push(Milestone({
                    percentage: threshold,
                    achievedAt: block.timestamp
                }));
                
                // Mint NFT badge
                uint256 badgeId = _nextBadgeId++;
                _safeMint(bank.owner, badgeId);
                _badgeToBankId[badgeId] = bankId;
                _badgeMilestone[badgeId] = threshold;
                
                emit MilestoneAchieved(bankId, threshold, badgeId);
                
                if (threshold == 100) {
                    emit GoalAchieved(bankId, bank.goalAmount, block.timestamp);
                }
            }
        }
    }
    
    /**
     * @dev Checks if a milestone has been achieved
     * @param bankId The ID of the PiggyBank
     * @param percentage The milestone percentage to check
     * @return exists True if milestone exists
     */
    function _hasMilestone(uint256 bankId, uint256 percentage) internal view returns (bool) {
        Milestone[] storage milestones = _milestones[bankId];
        for (uint256 i = 0; i < milestones.length; i++) {
            if (milestones[i].percentage == percentage) {
                return true;
            }
        }
        return false;
    }
    
    /**
     * @dev Updates the leaderboard with the bank's new total
     * @param bankId The ID of the PiggyBank
     */
    function _updateLeaderboard(uint256 bankId) internal {
        
        // Remove bank from leaderboard if it exists
        for (uint256 i = 0; i < _leaderboardBankIds.length; i++) {
            if (_leaderboardBankIds[i] == bankId) {
                _leaderboardBankIds[i] = _leaderboardBankIds[_leaderboardBankIds.length - 1];
                _leaderboardBankIds.pop();
                break;
            }
        }
        
        // Insert bank in sorted position
        _leaderboardBankIds.push(bankId);
        
        // Bubble sort to maintain order (top savers first)
        for (uint256 i = _leaderboardBankIds.length - 1; i > 0; i--) {
            if (_banks[_leaderboardBankIds[i]].totalDeposited > _banks[_leaderboardBankIds[i - 1]].totalDeposited) {
                uint256 temp = _leaderboardBankIds[i];
                _leaderboardBankIds[i] = _leaderboardBankIds[i - 1];
                _leaderboardBankIds[i - 1] = temp;
            } else {
                break;
            }
        }
        
        // Keep only top 10
        if (_leaderboardBankIds.length > 10) {
            _leaderboardBankIds.pop();
        }
    }
    
    /**
     * @dev Override required by Solidity for ERC721
     */
    function _update(address to, uint256 tokenId, address auth)
        internal
        override
        returns (address)
    {
        return super._update(to, tokenId, auth);
    }
    
    /**
     * @notice Returns the token URI for a badge
     * @param tokenId The badge token ID
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        
        uint256 milestone = _badgeMilestone[tokenId];
        
        // Simple JSON metadata (in production, this would point to IPFS or a server)
        return string(abi.encodePacked(
            '{"name":"PiggyBank Milestone Badge #',
            _toString(tokenId),
            '","description":"Achieved ',
            _toString(milestone),
            '% of savings goal","attributes":[{"trait_type":"Milestone","value":"',
            _toString(milestone),
            '%"}]}'
        ));
    }
    
    /**
     * @dev Converts uint256 to string
     */
    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            // casting to 'uint8' is safe because value % 10 is always 0-9
            // forge-lint: disable-next-line(unsafe-typecast)
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
    
    // ============ Receive Function ============
    
    /**
     * @notice Allows contract to receive ETH
     */
    receive() external payable {
        treasuryBalance += msg.value;
    }
}
