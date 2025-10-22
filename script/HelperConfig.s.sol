// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";

import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

import {ERC20Mock} from "@openzeppelin/contracts/mocks/ERC20Mock.sol";

import {LittStableCoin} from "../src/LittStableCoin.sol";

import {LSCEngine} from "../src/LSCEngine.sol";

contract HelperConfig is Script {
    struct NetworkConfig {
        address wbtcUsdPrice;
        address wethUsdPrice;
        address weth;
        address wbtc;
        uint256 deployerKey;
    }

    NetworkConfig public activeNetworkConfig;
    uint8 public constant DECIMALS = 8;
    int256 public constant ETH_USD_PRICE = 2000e8;
    int256 public constant BTC_USD_PRICE = 1000e8;
    uint256 public DEFAULT_ANVIL_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    uint256 public constant DEFAULT_ANCHOR_PRICE = 2000e8;

    constructor() {
        if (block.chainid == 11155111) {
            activeNetworkConfig = getSepoliaEthConfig();
        } else {
            activeNetworkConfig = getOrCreateAnvilEthConfig();
        }
    }

    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig(
            wethUsdPrice: 0x694AA1769357215DE4FAC081bf1f309aDC325306,
            wbtcUsdPrice: 0x1b44F3514812d835EB1BDB0acB33d3fA3351Ee43,
            weth: 0xdd13E55209Fd76AfE204dBda4007C227904f0a81,
            wbtc: 0x2f2a2543B76A4166549F7aaB2e75Bef0aefC5B0f,
            deployerKey: vm.envUint(DEFAULT_ANVIL_KEY);
        );
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        if (acutiveNetworkConfig.weth != address(0)) {
            return activeNetworkConfig;
        }
        vm.startBroadcast();
        MockV3Aggregator wbtcUsdPriceFeed = new MockV3Aggregator(
            DECIMALS,
            ETH_USD_PRICE
        );
        ERC20Mock wethMock = new ERC20Mock(
            "WETH",
            "WETH",
            msg.sender,
            1000e18
        );
        ERC20Mock wbtcMock = new ERC20Mock(
            "WBTC",
            "WBTC",
            msg.sender,
            1000e8
        );
        return
            NetworkConfig(
                wbtcUsdPrice: address(wbtcUsdPriceFeed),
                wethUsdPrice: address(wbtcUsdPriceFeed),
                weth: address(wethMock),
                wbtc: address(wbtcMock),
                deployerKey: vm.envUint(DEFAULT_ANVIL_KEY);
            );
}