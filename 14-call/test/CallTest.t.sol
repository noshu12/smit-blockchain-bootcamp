// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {CallReceiver, CallDemo} from "../src/CallDemo.sol";

contract CallTest is Test {
    CallReceiver public receiver;
    CallDemo public demo;

    function setUp() public {
        receiver = new CallReceiver();
        demo = new CallDemo();
        vm.deal(address(this), 10 ether);
    }

    // A (CallDemo) calls B (CallReceiver) — success flag true,
    // B's storage (number) changes.
    function testCallSetNumber() public {
        bool success = demo.callSetNumber(address(receiver), 42);
        assertTrue(success);
        assertEq(receiver.number(), 42);
    }

    // call() ka return data parhna — abi.decode se number wapas milta hai.
    function testCallGetNumber() public {
        demo.callSetNumber(address(receiver), 99);
        uint256 value = demo.callGetNumber(address(receiver));
        assertEq(value, 99);
    }

    // call{value} se ETH bhejna — B ka receive() trigger hota hai.
    function testCallSendEth() public {
        demo.callSendEth{value: 1 ether}(payable(address(receiver)));
        assertEq(receiver.receivedEth(), 1 ether);
        assertEq(address(receiver).balance, 1 ether);
    }

    // Failed call — success flag false hota hai to require revert karta hai.
    // CallDemo ke paas setNumber function nahi hai, is liye call fail hoti hai.
    function testRevertWhenCallFails() public {
        vm.expectRevert("call failed");
        demo.callSetNumber(address(demo), 42);
    }
}
