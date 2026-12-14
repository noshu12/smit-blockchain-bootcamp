// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Script, console} from "forge-std/Script.sol";
import {TokenSender} from "../src/TokenSender.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

/// @notice Sends 0.1 CCIP-BnM from Ethereum Sepolia to the TokenReceiver
///         on Avalanche Fuji through CCIP, paying the fee in LINK.
/// @dev Reads SENDER_ADDRESS and RECEIVER_ADDRESS from the environment.
///      The TokenSender contract must already hold CCIP-BnM and LINK.
///      The printed message ID traces the transfer on https://ccip.chain.link
contract SendTokens is Script {
    uint256 public constant AMOUNT_TO_SEND = 0.1 ether;

    function run() external returns (bytes32 messageId) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();
        address senderAddress = vm.envAddress("SENDER_ADDRESS");
        address receiverAddress = vm.envAddress("RECEIVER_ADDRESS");

        vm.startBroadcast(config.deployerKey);
        messageId = TokenSender(payable(senderAddress)).sendTokensPayLINK(
            helperConfig.FUJI_SELECTOR(), receiverAddress, config.ccipBnM, AMOUNT_TO_SEND
        );
        vm.stopBroadcast();

        console.log("CCIP message ID:");
        console.logBytes32(messageId);
    }
}
