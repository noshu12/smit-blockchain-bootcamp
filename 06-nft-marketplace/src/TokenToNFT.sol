// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
interface INoushadNFT {
    function mint(address to) external returns (uint256);
}
contract TokenToNFT {
    IERC20 public token;
    INoushadNFT public nft;
    uint256 public constant PRICE = 5 * 10 ** 18;
    address public owner;
    constructor(address _token, address _nft) {
        token = IERC20(_token);
        nft = INoushadNFT(_nft);
        owner = msg.sender;
    }
    function buyNFT() public {
        require(token.transferFrom(msg.sender, address(this), PRICE), "Payment failed");
        nft.mint(msg.sender);
    }
    function withdrawTokens() public {
        require(msg.sender == owner, "Only owner");
        token.transfer(owner, token.balanceOf(address(this)));
    }
}
