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

    ////////////////////////////////
    //       STATE VARIABLES      //
    ////////////////////////////////

    mapping(address token => address priceFeed) private s_priceFeeds; // token address -> price feed address
    LittStableCoin private immutable I_LSC; // the stable coin
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited; // user address ->
        // token address -> amount deposited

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

    constructor(address[] memory tokenAddress, address[] memory priceFeedAddress, address lscAddress) {
        // Use USD Price Feeds, ETH / USD, BTC / USD
        // check tokenAddress and priceFeedAddress are same length
        if (tokenAddress.length != priceFeedAddress.length) {
            revert LSCEngine__TokenAddressAndPriceFeedAddressMustBeSameLength();
        }
        // loop through tokenAddress and priceFeedAddress and add to s_priceFeeds mapping
        for (uint256 i = 0; i < tokenAddress.length; i++) {
            s_priceFeeds[tokenAddress[i]] = priceFeedAddress[i];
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

    function depositCollateralAndMintLsc() external { }

    function redeemCollateralForLsc() external { }

    function burnLsc() external { }

    function liquidate() external { }
}
