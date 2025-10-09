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
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { LittStableCoin } from "./LittStableCoin.sol";

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

/*
 * @title LSCEngine
 * @author Hazik

 * The system is designed to be as minimal as possible, and have the tokens maintain a 1 token == $1 peg at all times.
 * This is a stablecoin with the properties:
 * - Exogenously Collateralized
 * - Dollar Pegged
 * - Algorithmically Stable

 * It is similar to DAI if DAI had no governance, no fees, and was backed by only WETH and WBTC.

 * Our LSC system should always be "overcollateralized". At no point, should the value of
 * all collateral < the $ backed value of all the LSC.

 * @notice This contract is the core of the Decentralized Stablecoin system. It handles all the logic
 * for minting and redeeming LSC, as well as depositing and withdrawing collateral.
 * @notice This contract is based on the MakerDAO DSS system
 */

contract LSCEngine is ReentrancyGuard {
    ///////////////////////
    //       ERRORS      //
    ///////////////////////

    error LSCEngine__NeedsMoreThanZero();
    error LSCEngine__TokenAddressAndPriceFeedAddressMustBeSameLength();
    error LSCEngine__NotAllowedToken();
    error LSCEngine__TransferFailed();
    error LSCEngine__BreaksHealthFactor(uint256 healthFactor);

    ////////////////////////////////
    //       STATE VARIABLES      //
    ////////////////////////////////

    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant LIQUIDATION_THRESHOLD = 50; // 200% over collateralized
    uint256 private constant LIQUIDATION_PRECISION = 100;
    uint256 private constant MIN_HEALTH_FACTOR = 1;
    mapping(address token => address priceFeed) private s_priceFeeds; // token address -> price feed address
    LittStableCoin private immutable I_LSC; // the stable coin
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited; // user address ->
        // token address -> amount deposited
    mapping (address user => uint256 amountLscMinted) private s_LscMinted;
    address[] private s_collateralTokens;

    ///////////////////////
    //       EVENTS      //
    ///////////////////////

    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);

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
        if (s_priceFeeds[_token] == address(0)) {
            revert LSCEngine__NotAllowedToken();
        }
        _;
    }

    ///////////////////////
    //     FUNCTIONS     //
    ///////////////////////

    constructor(address[] memory tokenAddresses, address[] memory priceFeedAddress, address lscAddress) {
        // Use USD Price Feeds, ETH / USD, BTC / USD
        // check tokenAddress and priceFeedAddress are same length
        if (tokenAddresses.length != priceFeedAddress.length) {
            revert LSCEngine__TokenAddressAndPriceFeedAddressMustBeSameLength();
        }
        // loop through tokenAddress and priceFeedAddress and add to s_priceFeeds mapping
        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddress[i];
            s_collateralTokens.push(tokenAddresses[i]);
        }
        I_LSC = LittStableCoin(lscAddress);
    }

    ///////////////////////////////
    //    EXTERNAL FUNCTIONS     //
    ///////////////////////////////

    /*
    @notice follows CEI
    @param _tokenCollateralAddress: The address of the token to deposit as collateral
    @param _amountCollateral: The amount of collateral to deposit
    */

    function depositCollateral(
        address _tokenCollateralAddress,
        uint256 _amountCollateral
    )
        external
        moreThanZero(_amountCollateral)
        isAllowedToken(_tokenCollateralAddress)
        nonReentrant
    {
        s_collateralDeposited[msg.sender][_tokenCollateralAddress] += _amountCollateral;
        emit CollateralDeposited(msg.sender, _tokenCollateralAddress, _amountCollateral);
        bool success = IERC20(_tokenCollateralAddress).transferFrom(msg.sender, address(this), _amountCollateral);
        if (!success) {
            revert LSCEngine__TransferFailed();
        }
    }

    /*
     * @param amountDscToMint: The amount of DSC you want to mint
     * You can only mint DSC if you have enough collateral
     */
    function mindLsc(uint256 amountLscToMint) external moreThanZero(amountLscToMint) nonReentrant {
        s_LscMinted[msg.sender] += amountLscToMint;
        // check if they mint too much ($150 LSC for $100 ETH)
        _revertIfHealthFacterIsBroken(msg.sender);
    }

    function depositCollateralAndMintLsc() external { }

    function redeemCollateralForLsc() external { }

    function burnLsc() external { }

    function liquidate() external { }

    //////////////////////////////////////////////
    //    PRIVATE & INTERNAL VIEW FUNCTIONS     //
    //////////////////////////////////////////////

    /*
     * returns How close to liquidation a user is
     * If a user goes below 1, they can get lquidated
     */

    function _getAccountInformation(address _user) private view returns(uint256 totalLscMinted, uint256 collateralValueInUSD) {
        totalLscMinted = s_LscMinted[_user];
collateralValueInUSD = getAccountCollateralValue(_user);
    }

    function _healthFactor(address _user) private view returns(uint256) {
        // 1. Total LSC minted
        // 2. Total Collateral Value
        (uint256 totalLscMinted, uint256 collateralValueInUSD) = _getAccountInformation(_user);
        //  collateralValueInUSD / totalLscMinted; collateralValueInUSD / totalLscMinted; = 1 to 1 ratio its can easyily go under collateralized
        uint256 coollateralAdjustedForThreshold = (collateralValueInUSD * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
return (coollateralAdjustedForThreshold ^ PRECISION) / totalLscMinted; // if < 1 = liquidated
    }

    function _revertIfHealthFacterIsBroken(address _user) internal view {
        // 1. Check Health Factor (Do they have enough Collateral)
        // 2. Revert If They Dont
        uint256 userHealthFactor = _healthFactor(_user);
        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert LSCEngine__BreaksHealthFactor(userHealthFactor);
        }
    }

    //////////////////////////////////////////////
    //    PUBLIC & EXTERNAL VIEW FUNCTIONS     //
    //////////////////////////////////////////////

    function getAccountCollateralValue(address _user) public view returns (uint256 totalCollateralValueInUsd) {
        for (uint256 i = 0; i < s_collateralTokens.length; i++) {
address token = s_collateralTokens[i];
uint256 amount = s_collateralDeposited[_user][token];
totalCollateralValueInUsd += getUsdValue(token, amount);
        }
        return totalCollateralValueInUsd;
    }

    function getUsdValue(
        address token,
        uint256 amount // in WEI
    )
        public
        view
        returns (uint256)
    {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (, int256 price,,,) = priceFeed.latestRoundData();
        return (uint256(price) * ADDITIONAL_FEED_PRECISION * amount) / PRECISION;
    }
}
