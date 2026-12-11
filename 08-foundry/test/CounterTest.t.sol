// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {Counter} from "../src/Counter.sol";

contract CounterTest is Test {
    Counter counter;

    function setUp() external {
        counter = new Counter();
    }

    function testSetNumber() public {
        counter.setNumber(42);
        assertEq(counter.number(), 42);
    }

    function testIncrement() public {
        counter.setNumber(0);
        counter.increment();
        assertEq(counter.number(), 1);
    }

    function testDecrement() public {
        counter.setNumber(5);
        counter.decrement();
        assertEq(counter.number(), 4);
    }

    function testDecrementRevertsAtZero() public {
        vm.expectRevert("Cannot decrement below zero");
        counter.decrement();
    }

    function testFuzzSetNumber(uint256 x) public {
        counter.setNumber(x);
        assertEq(counter.number(), x);
    }
}
