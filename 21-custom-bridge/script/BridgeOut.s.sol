// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BridgeToken} from "../src/BridgeToken.sol";
import {CustomBridge} from "../src/CustomBridge.sol";

/// @notice Sends 1 BRG from this chain to the deployer's own address on the
/// other chain. Claims faucet tokens first if the balance is too low.
/// The relayer backend then picks up the BridgeOut event and mints on the
/// destination chain. Reads BRIDGE_ADDRESS from the environment.
contract BridgeOut is Script {
    uint256 internal constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 internal constant FUJI_CHAIN_ID = 43113;
    uint256 internal constant AMOUNT = 1 ether;

    function run() external returns (bytes32 transferId) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        CustomBridge bridge = CustomBridge(vm.envAddress("BRIDGE_ADDRESS"));
        BridgeToken token = bridge.token();

        uint256 destinationChainId;
        if (block.chainid == SEPOLIA_CHAIN_ID) {
            destinationChainId = FUJI_CHAIN_ID;
        } else if (block.chainid == FUJI_CHAIN_ID) {
            destinationChainId = SEPOLIA_CHAIN_ID;
        } else {
            revert("BridgeOut: run this on Sepolia or Fuji");
        }

        vm.startBroadcast(deployerPrivateKey);

        if (token.balanceOf(deployer) < AMOUNT) {
            token.faucet();
        }
        transferId = bridge.bridgeOut(destinationChainId, deployer, AMOUNT);

        vm.stopBroadcast();

        console.log("Sent 1 BRG to chain:", destinationChainId);
        console.log("Transfer ID:");
        console.logBytes32(transferId);
    }
}
