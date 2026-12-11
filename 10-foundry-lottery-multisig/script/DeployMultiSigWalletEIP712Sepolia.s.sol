// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {MultiSigWalletEIP712} from "../src/MultiSigWalletEIP712.sol";

contract DeployMultiSigWalletEIP712Sepolia is Script {
    function run() external returns (MultiSigWalletEIP712) {
        address[] memory owners = new address[](3);
        owners[0] = 0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978; // Sepolia A1
        owners[1] = 0x0C3c0841AecE5F151b425a77cCF2E1D69d7012C1; // Sepolia A2
        owners[2] = 0xDeE6B6a0817C9f9014E673fd482587665A252DA1; // Sepolia A3

        vm.startBroadcast();
        MultiSigWalletEIP712 wallet = new MultiSigWalletEIP712(owners, 2);
        vm.stopBroadcast();

        console.log("Wallet deployed to:", address(wallet));
        return wallet;
    }
}
