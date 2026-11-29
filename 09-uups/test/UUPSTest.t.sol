// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {BoxV1} from "../src/BoxV1.sol";
import {BoxV2} from "../src/BoxV2.sol";

contract UUPSTest is Test {
    BoxV1 public boxV1;
    BoxV2 public boxV2;
    ERC1967Proxy public proxy;

    function setUp() public {
        boxV1 = new BoxV1();
        // Proxy deploy: V1 implementation + initialize(42) ek saath
        proxy = new ERC1967Proxy(
            address(boxV1),
            abi.encodeCall(BoxV1.initialize, (42))
        );
    }

    // V1 pe number 42 hai
    function testV1NumberIs42() public view {
        assertEq(BoxV1(address(proxy)).number(), 42);
    }

    // Upgrade ke baad number abhi bhi 42, phir increment se 43
    function testUpgradeToV2KeepsNumber() public {
        boxV2 = new BoxV2();
        BoxV1(address(proxy)).upgradeToAndCall(address(boxV2), "");
        assertEq(BoxV2(address(proxy)).number(), 42);
        BoxV2(address(proxy)).increment();
        assertEq(BoxV2(address(proxy)).number(), 43);
    }

    // Owner ke ilawa koi upgrade nahi kar sakta
    function testNonOwnerCannotUpgrade() public {
        boxV2 = new BoxV2();
        address stranger = address(0x1234);
        vm.prank(stranger);
        vm.expectRevert();
        BoxV1(address(proxy)).upgradeToAndCall(address(boxV2), "");
    }
}