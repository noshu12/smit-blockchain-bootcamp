// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

// Box V2 — doosra version: V1 ka sab kuch + ek naya kaam increment().
// Storage ka order V1 jaisa hi hai (number pehle) — is liye upgrade safe hai.
contract BoxV2 is Initializable, OwnableUpgradeable, UUPSUpgradeable {
    uint256 public number;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(uint256 _number) public initializer {
        __Ownable_init(msg.sender);
        number = _number;
    }

    function setNumber(uint256 _number) public {
        number = _number;
    }

    // V2 ka naya kaam: number ek se barhao
    function increment() public {
        number += 1;
    }

    // Upgrade ki ijazat: sirf owner
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}