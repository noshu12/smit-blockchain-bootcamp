// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract HelperConfig is Script {
    struct NetworkConfig {
        uint256 entranceFee;
        uint256 interval;
        address vrfCoordinator;
        bytes32 gasLane;
        uint256 subscriptionId;
        uint32 callbackGasLimit;
        address link;
        uint256 deployerKey;
        address usdc;
        uint256 usdcEntranceFee;
    }

    NetworkConfig public activeNetworkConfig;

    uint256 public constant DEFAULT_ANVIL_PRIVATE_KEY =
        0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    constructor() {
        if (block.chainid == 11155111) {
            activeNetworkConfig = getSepoliaEthConfig();
        } else {
            activeNetworkConfig = getOrCreateAnvilEthConfig();
        }
    }

    function getActiveNetworkConfig() external view returns (NetworkConfig memory) {
        return activeNetworkConfig;
    }

    function getSepoliaEthConfig() public view returns (NetworkConfig memory) {
        return NetworkConfig({
            entranceFee: 0.01 ether,
            interval: 30,
            vrfCoordinator: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B,
            gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae,
            // NOTE: ye ek NAYI VRF v2.5 subscription hai — purani v2 wali (12606) v2.5 par nahi chalegi.
            // Nayi subscription 2026-12-12 ko banayi gayi (tx 0x7d2ca8bc1546f18a17c1511d7ced4bd41678e0564a6372a2c75ca47991d1fb07).
            // Script ne galat ID print ki thi (80376358...); asal ID website se li gayi hai.
            // Purani v2 subscription 12606 cancel kar ke us ka LINK (~47.25) reclaim karo,
            // phir is nayi subscription ko LINK se fund karo.
            subscriptionId: 69302885100753804966886006595739262673777226965305508980688619780963339770438,
            callbackGasLimit: 300000,
            link: 0x779877A7B0D9E8603169DdbD7836e478b4624789,
            deployerKey: vm.envUint("PRIVATE_KEY"),
            usdc: 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238,
            usdcEntranceFee: 10000000
        });
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        if (activeNetworkConfig.vrfCoordinator != address(0)) {
            return activeNetworkConfig;
        }

        uint96 baseFee = 0.25 ether;
        uint96 gasPriceLink = 1e9;
        int256 weiPerUnitLink = 4e15;

        vm.startBroadcast(DEFAULT_ANVIL_PRIVATE_KEY);
        VRFCoordinatorV2_5Mock vrfCoordinatorMock =
            new VRFCoordinatorV2_5Mock(baseFee, gasPriceLink, weiPerUnitLink);
        MockUSDC mockUsdc = new MockUSDC();
        uint256 subscriptionId = vrfCoordinatorMock.createSubscription();
        // NOTE: v2.5 mock har fulfillment par ~62.5 LINK charge karta hai
        // (base fee 0.25 ETH / weiPerUnitLink). 3 ether kaafi nahi hai,
        // is liye 1000 LINK fund karte hain.
        vrfCoordinatorMock.fundSubscription(subscriptionId, 1000 ether);
        vm.stopBroadcast();

        return NetworkConfig({
            entranceFee: 0.01 ether,
            interval: 30,
            vrfCoordinator: address(vrfCoordinatorMock),
            gasLane: 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c,
            subscriptionId: subscriptionId,
            callbackGasLimit: 300000,
            link: address(0),
            deployerKey: DEFAULT_ANVIL_PRIVATE_KEY,
            usdc: address(mockUsdc),
            usdcEntranceFee: 10000000
        });
    }
}
