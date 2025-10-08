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

// import { OracleLib, AggregatorV3Interface } from "./libraries/OracleLib.sol";
// The correct path for ReentrancyGuard in latest Openzeppelin contracts is
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { LittStableCoin } from "./LittStableCoin.sol";

/*
 * @title DSCEngine
 * @author Hazik

 * The system is designed to be as minimal as possible, and have the tokens maintain a 1 token == $1 peg at all times.
 * This is a stablecoin with the properties:
 * - Exogenously Collateralized
 * - Dollar Pegged
 * - Algorithmically Stable

 * It is similar to DAI if DAI had no governance, no fees, and was backed by only WETH and WBTC.

 * Our DSC system should always be "overcollateralized". At no point, should the value of
 * all collateral < the $ backed value of all the DSC.

 * @notice This contract is the core of the Decentralized Stablecoin system. It handles all the logic
 * for minting and redeeming DSC, as well as depositing and withdrawing collateral.
 * @notice This contract is based on the MakerDAO DSS system
 */

contract LSCEngine {
    ///////////////////////
    //       ERRORS      //
    ///////////////////////

    error LSCEngine__NeedsMoreThanZero();
    error LSCEngine__TokenAddressAndPriceFeedAddressMustBeSameLength();

    ////////////////////////////////
    //       STATE VARIABLES      //
    ////////////////////////////////

    mapping (address token => address priceFeed) private s_priceFeeds; // token address -> price feed address
    LittStableCoin private immutable i_lsc; // the stable coin


    ///////////////////////
    //     MODIFIERS     //
    ///////////////////////

    modifier moreThanZero(uint256 _amount) {
        if (_amount == 0) {
            revert LSCEngine__NeedsMoreThanZero();
        }
        _;
    }

    modifier isAllowedToken(address _token) {
        // check if token is allowed
        _;
        
    }

    ///////////////////////
    //     FUNCTIONS     //
    ///////////////////////

    constructor(address[] memory tokenAddress, address[] memory priceFeedAddress, address lscAddress) {
        // Use USD Price Feeds, ETH / USD, BTC / USD
        // check tokenAddress and priceFeedAddress are same length
        if (tokenAddress.length != priceFeedAddress.length) {
            revert LSCEngine__TokenAddressAndPriceFeedAddressMustBeSameLength();
        }
        // loop through tokenAddress and priceFeedAddress and add to s_priceFeeds mapping
        for (uint i = 0; i < tokenAddress.length; i++) {
            s_priceFeeds[tokenAddress[i]] = priceFeedAddress[i];
        }
        i_lsc = LittStableCoin(lscAddress);
    }

    ///////////////////////////////
    //    EXTERNAL FUNCTIONS     //
    ///////////////////////////////

    /*
    @param _tokenCollateralAddress: The address of the token to deposit as collateral
    @param _amountCollateral: The amount of collateral to deposit
    */
    function depositCollateral(address _tokenCollateralAddress, uint256 _amountCollateral)  external moreThanZero(_amountCollateral) {
        
    }
    function depositCollateralAndMintLsc() external {}

    function redeemCollateralForLsc() external {}

    function burnLsc() external {}

    function liquidate() external {}
}