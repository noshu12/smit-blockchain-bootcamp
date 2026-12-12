// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ERC20Burnable, ERC20} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/*
 * @title CustomStablecoin
 * @author Noushad Alam
 * @notice Assignment 19 ka stablecoin token (CSC). 1 CSC = $1 hamesha.
 * Ye 18-stablecoin wale DSC jaisa hai, lekin is ka naam aur symbol alag hai
 * taake ye assignment 19 ka apna token ho.
 *
 * Collateral: Exogenous (WETH)
 * Minting: Algorithmic (sirf engine kar sakta hai)
 * Relative Stability: Pegged to USD
 *
 * Is contract ka owner StablecoinEngine ka PROXY hota hai.
 * Proxy ke peeche V1 ho ya V2, owner hamesha proxy address hi rehta hai,
 * is liye upgrade ke baad bhi mint/burn ka haq engine ke paas hi rehta hai.
 */
contract CustomStablecoin is ERC20Burnable, Ownable {
    error CustomStablecoin__AmountMustBeMoreThanZero();
    error CustomStablecoin__BurnAmountExceedsBalance();
    error CustomStablecoin__NotZeroAddress();

    constructor() ERC20("CustomStablecoin", "CSC") Ownable(msg.sender) {}

    function burn(uint256 _amount) public override onlyOwner {
        uint256 balance = balanceOf(msg.sender);
        if (_amount <= 0) {
            revert CustomStablecoin__AmountMustBeMoreThanZero();
        }
        if (balance < _amount) {
            revert CustomStablecoin__BurnAmountExceedsBalance();
        }
        super.burn(_amount);
    }

    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) {
            revert CustomStablecoin__NotZeroAddress();
        }
        if (_amount <= 0) {
            revert CustomStablecoin__AmountMustBeMoreThanZero();
        }
        _mint(_to, _amount);
        return true;
    }
}
