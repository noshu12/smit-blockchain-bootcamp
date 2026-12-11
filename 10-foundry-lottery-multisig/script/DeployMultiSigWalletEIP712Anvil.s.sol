// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {MultiSigWalletEIP712} from "../src/MultiSigWalletEIP712.sol";

contract DeployMultiSigWalletEIP712Anvil is Script {
    function run() external returns (MultiSigWalletEIP712) {
        address[] memory owners = new address[](3);
        owners[0] = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266; // Anvil Account 0
        owners[1] = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8; // Anvil Account 1
        owners[2] = 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC; // Anvil Account 2

        vm.startBroadcast();
        MultiSigWalletEIP712 wallet = new MultiSigWalletEIP712(owners, 2);
        vm.stopBroadcast();

        console.log("Wallet deployed to:", address(wallet));
        return wallet;
    }
}