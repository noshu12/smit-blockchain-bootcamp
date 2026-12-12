// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Logic, Proxy} from "../src/DelegateCallDemo.sol";

contract DelegateCallTest is Test {
    Logic public logic;
    Proxy public proxy;

    function setUp() public {
        logic = new Logic();
        proxy = new Proxy(address(logic));
    }

    // delegatecall: Logic ka code, Proxy ka storage
    function testDelegateCallChangesProxyStorage() public {
        proxy.setNumberViaDelegatecall(42);
        assertEq(proxy.number(), 42); // Proxy ka number badla
        assertEq(logic.number(), 0); // Logic ka number nahi badla
    }

    // call: Logic ka code, Logic ka storage
    function testCallChangesLogicStorage() public {
        proxy.setNumberViaCall(99);
        assertEq(proxy.number(), 0); // Proxy ka number nahi badla
        assertEq(logic.number(), 99); // Logic ka number badla
    }

    // Dono ek saath: pehle delegatecall(42), phir call(99)
    function testDelegateCallThenCall() public {
        proxy.setNumberViaDelegatecall(42);
        proxy.setNumberViaCall(99);
        assertEq(proxy.number(), 42);
        assertEq(logic.number(), 99);
    }

    // msg.sender: delegatecall mein Logic ka code original caller ko dekhta hai,
    // normal call mein Logic ka code Proxy ko dekhta hai.
    function testDelegatecallSeesOriginalCaller() public {
        // delegatecall — msg.sender = ye test contract (original caller)
        assertEq(proxy.getSenderViaDelegatecall(), address(this));
        // call — msg.sender = Proxy (jo call kar raha hai)
        assertEq(proxy.getSenderViaCall(), address(proxy));
    }
}
