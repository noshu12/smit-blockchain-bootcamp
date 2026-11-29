// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// Logic contract: is ka CODE chalega, lekin STORAGE Proxy ka use hoga
contract Logic {
    uint256 public number; // slot 0

    function setNumber(uint256 _number) public {
        number = _number;
    }
}

// Proxy contract: is ka STORAGE use hoga, CODE Logic ka chalega
contract Proxy {
    uint256 public number; // slot 0 — Logic ke number se match karna LAZMI hai
    address public implementation; // slot 1

    constructor(address _implementation) {
        implementation = _implementation;
    }

    // delegatecall: Logic ka code, Proxy ka storage
    function setNumberViaDelegatecall(uint256 _number) public {
        (bool success, ) = implementation.delegatecall(
            abi.encodeWithSignature("setNumber(uint256)", _number)
        );
        require(success, "delegatecall failed");
    }

    // call: Logic ka code, Logic ka storage (farq dikhane ke liye)
    function setNumberViaCall(uint256 _number) public {
        (bool success, ) = implementation.call(
            abi.encodeWithSignature("setNumber(uint256)", _number)
        );
        require(success, "call failed");
    }
}
