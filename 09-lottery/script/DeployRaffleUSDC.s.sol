// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {RaffleUSDC} from "../src/RaffleUSDC.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract DeployRaffleUSDC is Script {
    function run() external returns (RaffleUSDC, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();

        vm.startBroadcast(config.deployerKey);
        RaffleUSDC raffleUsdc = new RaffleUSDC(
            config.usdcEntranceFee,
            config.interval,
            config.usdc,
            config.vrfCoordinator,
            config.gasLane,
            config.subscriptionId,
            config.callbackGasLimit
        );
        if (block.chainid == 31337) {
            VRFCoordinatorV2_5Mock(config.vrfCoordinator).addConsumer(
                config.subscriptionId,
                address(raffleUsdc)
            );
        }
        vm.stopBroadcast();

        return (raffleUsdc, helperConfig);
    }
}
