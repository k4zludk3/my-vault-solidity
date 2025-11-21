// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

/// @title SimpleVault
/// @notice Secure vault allowing users to deposit and withdraw ETH. Owner can perform emergency withdrawals.
contract SimpleVault is Ownable, ReentrancyGuard, Pausable {
    mapping(address => uint256) private balances;

    event Deposit(address indexed user, uint256 amount, uint256 balance);
    event Withdraw(address indexed user, uint256 amount, uint256 balance);
    event EmergencyWithdraw(address indexed owner, address indexed to, uint256 amount);

    constructor(address initialOwner) Ownable(initialOwner) {}

    /// @notice Deposit ETH to the vault. Emits Deposit.
    function deposit() external payable whenNotPaused {
        require(msg.value > 0, "No ETH sent");
        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value, balances[msg.sender]);
    }

    /// @notice Withdraw up to the caller's balance. Uses checks-effects-interactions and reentrancy guard.
    /// @param amount Amount of wei to withdraw.
    function withdraw(uint256 amount) external nonReentrant whenNotPaused {
        require(amount > 0, "Amount must be > 0");
        uint256 userBal = balances[msg.sender];
        require(userBal >= amount, "Insufficient balance");
        require(address(this).balance >= amount, "Insufficient contract balance");

        // Effects
        balances[msg.sender] = userBal - amount;

        // Interaction
        (bool sent, ) = payable(msg.sender).call{value: amount}("");
        require(sent, "ETH transfer failed");

        emit Withdraw(msg.sender, amount, balances[msg.sender]);
    }

    /// @notice Fallback to accept plain ETH transfers and credit to sender's balance.
    receive() external payable {
        require(msg.value > 0, "No ETH sent");
        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value, balances[msg.sender]);
    }

    fallback() external payable {
        if (msg.value > 0) {
            balances[msg.sender] += msg.value;
            emit Deposit(msg.sender, msg.value, balances[msg.sender]);
        }
    }

    /// @notice Owner emergency withdrawal to recover ETH from the contract.
    /// @param to Recipient of the withdrawn ETH.
    /// @param amount Amount in wei to withdraw.
    function emergencyWithdraw(address payable to, uint256 amount) external onlyOwner nonReentrant {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be > 0");
        require(address(this).balance >= amount, "Insufficient contract balance");

        (bool sent, ) = to.call{value: amount}("");
        require(sent, "Emergency transfer failed");

        emit EmergencyWithdraw(msg.sender, to, amount);
    }

    /// @notice View balance of a user in the vault.
    function balanceOf(address user) external view returns (uint256) {
        return balances[user];
    }

    /// @notice Contract ETH balance.
    function contractBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }
}