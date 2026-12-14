// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BridgeToken} from "../src/BridgeToken.sol";
import {CustomBridge} from "../src/CustomBridge.sol";

/// @notice Deploys BridgeToken + CustomBridge on one chain and wires them
/// together. Run it once on Sepolia and once on Fuji. The deployer becomes
/// the owner and the authorized relayer on both chains, and the other chain
/// is allowlisted as the destination.
contract DeployBridge is Script {
    uint256 internal constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 internal constant FUJI_CHAIN_ID = 43113;

    function run() external returns (BridgeToken token, CustomBridge bridge) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        uint256 destinationChainId;
        if (block.chainid == SEPOLIA_CHAIN_ID) {
            destinationChainId = FUJI_CHAIN_ID;
        } else if (block.chainid == FUJI_CHAIN_ID) {
            destinationChainId = SEPOLIA_CHAIN_ID;
        } else {
            revert("DeployBridge: run this on Sepolia or Fuji");
        }

        vm.startBroadcast(deployerPrivateKey);

        token = new BridgeToken();
        bridge = new CustomBridge(address(token), deployer);
        token.setBridge(address(bridge));
        bridge.allowlistDestinationChain(destinationChainId, true);

        vm.stopBroadcast();

        console.log("Chain ID:", block.chainid);
        console.log("BridgeToken:", address(token));
        console.log("CustomBridge:", address(bridge));
        console.log("Relayer:", deployer);
        console.log("Allowlisted destination chain:", destinationChainId);
    }
}
