// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {BoxV1} from "../src/BoxV1.sol";
import {BoxV2} from "../src/BoxV2.sol";

// Anvil par deploy karne ke liye:
// forge script script/DeployUUPSAnvil.s.sol:DeployUUPSAnvil --rpc-url http://localhost:8545 --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 --broadcast
// Upgrade cast se manually karna hai (sir ko dikhane ke liye).
contract DeployUUPSAnvil is Script {
    function run() external {
        vm.startBroadcast();
        BoxV1 boxV1 = new BoxV1();
        console.log("BoxV1 implementation:", address(boxV1));
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(boxV1),
            abi.encodeCall(BoxV1.initialize, (42))
        );
        console.log("Proxy (BoxV1):", address(proxy));
        BoxV2 boxV2 = new BoxV2();
        console.log("BoxV2 implementation:", address(boxV2));
        vm.stopBroadcast();
    }
}