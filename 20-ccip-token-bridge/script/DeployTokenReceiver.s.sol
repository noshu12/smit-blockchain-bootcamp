// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Script} from "forge-std/Script.sol";
import {TokenReceiver} from "../src/TokenReceiver.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

/// @notice Deploys TokenReceiver on the destination chain (Avalanche Fuji)
///         and allowlists Ethereum Sepolia plus the TokenSender contract.
/// @dev Reads SENDER_ADDRESS from the environment: the TokenSender address
///      deployed on Sepolia by DeployTokenSender.
contract DeployTokenReceiver is Script {
    function run() external returns (TokenReceiver) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();
        address senderAddress = vm.envAddress("SENDER_ADDRESS");

        vm.startBroadcast(config.deployerKey);
        TokenReceiver receiver = new TokenReceiver(config.router);
        receiver.allowlistSourceChain(helperConfig.SEPOLIA_SELECTOR(), true);
        receiver.allowlistSender(senderAddress, true);
        vm.stopBroadcast();

        return receiver;
    }
}
