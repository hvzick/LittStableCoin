// SPDX-License-Identifier: MIT

// This is considered an Exogenous, Decentralized, Anchored (pegged), Crypto Collateralized low volitility coin

// Layout of Contract:
// version
// imports
// interfaces, libraries, contracts
// errors
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions

pragma solidity ^0.8.20;

import { ERC20Burnable, ERC20 } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

/*
 * @title DecentralizedStableCoin
 * @author Patrick Collins
 * Collateral: Exogenous
 * Minting (Stability Mechanism): Decentralized (Algorithmic)
 * Value (Relative Stability): Anchored (Pegged to USD)
 * Collateral Type: Crypto
 *
* This is the contract meant to be owned by DSCEngine. It is a ERC20 token that can be minted and burned by the
DSCEngine smart contract.
 */

contract LittStableCoin is ERC20Burnable, Ownable {
    error LittStableCoin__MustBeMoreThanZero();
    error LittStableCoin__BurnAmountExceedsBalance();
    error LittStableCoin__NotZeroAddress();

    constructor() ERC20("LittStableCoin", "LSC")  Ownable(0xe65EAC370dB1079688f8e1e4B9a35A841aac2bac) {}

    function burn(uint256 _amount) public override onlyOwner {
        uint256 balance = balanceOf(msg.sender);
        if (_amount <= 0) {
            revert LittStableCoin__MustBeMoreThanZero();
        }
        if (_amount > balance) {
            revert LittStableCoin__BurnAmountExceedsBalance();
        }
        super.burn(_amount);
    }

    // minting function callable only by the owner (DSCEngine)
    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) {
            revert LittStableCoin__NotZeroAddress();
        }
        if (_amount <= 0) {
            revert LittStableCoin__MustBeMoreThanZero();
        }
        _mint(_to, _amount);
        return true;
    }
}