// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Script} from "forge-std/Script.sol";
import {TokenSender} from "../src/TokenSender.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

/// @notice Deploys TokenSender on the source chain (Ethereum Sepolia)
///         and allowlists Avalanche Fuji as a destination.
contract DeployTokenSender is Script {
    function run() external returns (TokenSender) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();

        vm.startBroadcast(config.deployerKey);
        TokenSender sender = new TokenSender(config.router, config.link);
        sender.allowlistDestinationChain(helperConfig.FUJI_SELECTOR(), true);
        vm.stopBroadcast();

        return sender;
    }
}
