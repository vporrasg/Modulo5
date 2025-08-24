// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "./DappToken.sol";
import "./LPToken.sol";

contract TokenFarm {
    string public name = "Proportional Token Farm";
    address public owner;
    DappToken public dappToken;
    LPToken public lpToken;
    uint256 public constant REWARD_PER_BLOCK = 1e18;

    uint256 public totalStakingBalance;
    address[] public stakers;

    mapping(address => uint256) public stakingBalance;
    mapping(address => uint256) public checkpoints;
    mapping(address => uint256) public pendingRewards;
    mapping(address => bool) public hasStaked;
    mapping(address => bool) public isStaking;

    // Eventos
    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event RewardsClaimed(address indexed user, uint256 amount);
    event RewardsDistributed();

    constructor(DappToken _dappToken, LPToken _lpToken) {
        dappToken = _dappToken;
        lpToken = _lpToken;
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    function deposit(uint256 _amount) external {
        require(_amount > 0, "Amount must be > 0");

        distributeRewards(msg.sender);

        lpToken.transferFrom(msg.sender, address(this), _amount);

        stakingBalance[msg.sender] += _amount;
        totalStakingBalance += _amount;

        if (!hasStaked[msg.sender]) {
            stakers.push(msg.sender);
            hasStaked[msg.sender] = true;
        }

        isStaking[msg.sender] = true;

        if (checkpoints[msg.sender] == 0) {
            checkpoints[msg.sender] = block.number;
        }

        emit Deposit(msg.sender, _amount);
    }

    function withdraw() external {
        require(isStaking[msg.sender], "Not staking");

        uint256 balance = stakingBalance[msg.sender];
        require(balance > 0, "No balance to withdraw");

        distributeRewards(msg.sender);

        stakingBalance[msg.sender] = 0;
        totalStakingBalance -= balance;
        isStaking[msg.sender] = false;

        lpToken.transfer(msg.sender, balance);

        emit Withdraw(msg.sender, balance);
    }

    function claimRewards() external {
        uint256 pendingAmount = pendingRewards[msg.sender];
        require(pendingAmount > 0, "No rewards to claim");

        pendingRewards[msg.sender] = 0;
        dappToken.mint(msg.sender, pendingAmount);

        emit RewardsClaimed(msg.sender, pendingAmount);
    }

    function distributeRewardsAll() external onlyOwner {
        for (uint i = 0; i < stakers.length; i++) {
            address user = stakers[i];
            if (isStaking[user]) {
                distributeRewards(user);
            }
        }
        emit RewardsDistributed();
    }

    function distributeRewards(address beneficiary) private {
        uint256 lastCheckpoint = checkpoints[beneficiary];
        if (lastCheckpoint == 0) {
            checkpoints[beneficiary] = block.number;
            return;
        }

        uint256 blocksPassed = block.number - lastCheckpoint;
        if (blocksPassed == 0 || totalStakingBalance == 0) {
            return;
        }

        uint256 userBalance = stakingBalance[beneficiary];
        if (userBalance == 0) {
            checkpoints[beneficiary] = block.number;
            return;
        }

        // Recompensa proporcional
        uint256 share = (userBalance * 1e18) / totalStakingBalance; // Escalado para precisión
        uint256 reward = (REWARD_PER_BLOCK * blocksPassed * share) / 1e18;

        pendingRewards[beneficiary] += reward;
        checkpoints[beneficiary] = block.number;
    }
}
