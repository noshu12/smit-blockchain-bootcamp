// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

// Box V1 — pehla version: sirf number set kar sakte hain.
// Proxy ke peeche ye logic chalega. Upgrade sirf owner kar sakta hai.
contract BoxV1 is Initializable, OwnableUpgradeable, UUPSUpgradeable {
    uint256 public number;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    // Proxy deploy hote waqt ek dafa chalti hai (constructor ki jagah)
    function initialize(uint256 _number) public initializer {
        __Ownable_init(msg.sender);
        number = _number;
    }

    function setNumber(uint256 _number) public {
        number = _number;
    }

    // Upgrade ki ijazat: sirf owner
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}