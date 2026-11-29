// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
contract NoushadAlam is ERC20 {
    constructor() ERC20("NoushadAlam", "NALAM") {
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }
}
