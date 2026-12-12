// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/*
 * @title ERC20Mock
 * @notice Ye nakli ERC20 token hai, testing ke liye.
 * OpenZeppelin v5 mein mocks nahi hote, is liye apna mock banaya hai.
 * Is ko mint kar sakte hain, ye Anvil par WETH aur WBTC ki jagah kaam aayega.
 */
contract ERC20Mock is ERC20 {
    constructor() ERC20("ERC20Mock", "E20M") {}

    function mint(address account, uint256 amount) public {
        _mint(account, amount);
    }

    function burn(address account, uint256 amount) public {
        _burn(account, amount);
    }
}