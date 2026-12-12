// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// Logic contract: is ka CODE chalega, lekin STORAGE Proxy ka use hoga
contract Logic {
    uint256 public number; // slot 0

    function setNumber(uint256 _number) public {
        number = _number;
    }

    // msg.sender batata hai — delegatecall mein ye original caller hota hai,
    // normal call mein ye Proxy hota hai. (Sirf parhne ke liye, storage nahi.)
    function whoAmI() public view returns (address) {
        return msg.sender;
    }
}

// Proxy contract: is ka STORAGE use hoga, CODE Logic ka chalega
contract Proxy {
    // Note: Proxy ka number seedha kabhi nahi likha jata — sirf delegatecall
    // se Logic ka code is ko badalta hai, is liye ye lint warning yahan disable hai.
    // forge-lint: disable-next-line(uninitialized-state)
    uint256 public number; // slot 0 — Logic ke number se match karna LAZMI hai
    // Immutable hai — constructor mein ek dafa set hota hai, kabhi nahi badalta,
    // is liye delegatecall ka target provably trusted hai.
    address public immutable implementation; // slot 1

    constructor(address _implementation) {
        require(_implementation != address(0), "zero address");
        implementation = _implementation;
    }

    // delegatecall: Logic ka code, Proxy ka storage
    // Note: implementation constructor mein set hota hai aur proxy ka
    // poora kaam hi is par delegatecall karna hai — ye trusted hai.
    // (delegatecall ek hi line mein hai taake lint disable comment kaam kare.)
    function setNumberViaDelegatecall(uint256 _number) public {
        // forge-lint: disable-next-line(controlled-delegatecall)
        (bool success, ) = implementation.delegatecall(abi.encodeWithSignature("setNumber(uint256)", _number));
        require(success, "delegatecall failed");
    }

    // call: Logic ka code, Logic ka storage (farq dikhane ke liye)
    function setNumberViaCall(uint256 _number) public {
        (bool success, ) = implementation.call(
            abi.encodeWithSignature("setNumber(uint256)", _number)
        );
        require(success, "call failed");
    }

    // delegatecall se msg.sender poochna — Logic ka code original caller dekhta hai.
    // Note: ye view nahi ho sakta — Solidity low-level call/delegatecall ko
    // view function mein allow nahi karta, halan ke whoAmI() khud view hai.
    function getSenderViaDelegatecall() public returns (address) {
        // forge-lint: disable-next-line(controlled-delegatecall)
        (bool success, bytes memory data) = implementation.delegatecall(abi.encodeWithSignature("whoAmI()"));
        require(success, "delegatecall failed");
        return abi.decode(data, (address));
    }

    // normal call se msg.sender poochna — Logic ka code Proxy ko dekhta hai.
    // Note: ye view nahi ho sakta — Solidity .call() ko view function mein
    // allow nahi karta (delegatecall ko karta hai), halan ke whoAmI() khud view hai.
    function getSenderViaCall() public returns (address) {
        (bool success, bytes memory data) = implementation.call(
            abi.encodeWithSignature("whoAmI()")
        );
        require(success, "call failed");
        return abi.decode(data, (address));
    }
}
