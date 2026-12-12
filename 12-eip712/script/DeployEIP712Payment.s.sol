// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {EIP712Payment} from "../src/EIP712Payment.sol";

contract DeployEIP712Payment is Script {
    function run() external returns (EIP712Payment) {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);

        vm.startBroadcast(deployerKey);
        EIP712Payment payment = new EIP712Payment(deployer);
        vm.stopBroadcast();

        console.log("EIP712Payment deployed to:", address(payment));
        console.log("Owner:", deployer);
        return payment;
    }
}
