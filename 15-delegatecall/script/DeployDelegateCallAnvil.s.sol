// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {Logic, Proxy} from "../src/DelegateCallDemo.sol";

// Anvil par deploy karne ke liye:
// forge script script/DeployDelegateCallAnvil.s.sol --rpc-url http://localhost:8545 --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 --broadcast
contract DeployDelegateCallAnvil is Script {
    function run() external {
        vm.startBroadcast();
        Logic logic = new Logic();
        console.log("Logic deployed to:", address(logic));
        Proxy proxy = new Proxy(address(logic));
        console.log("Proxy deployed to:", address(proxy));
        vm.stopBroadcast();
    }
}