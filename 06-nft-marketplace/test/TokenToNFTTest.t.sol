// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/TokenToNFT.sol";
import "../src/NoushadAlam.sol";
import "../src/NoushadNFT.sol";

contract TokenToNFTTest is Test {
    NoushadAlam public token;
    NoushadNFT public nft;
    TokenToNFT public market;
    address public alice = address(0xA11CE);

    function setUp() public {
        token = new NoushadAlam();
        nft = new NoushadNFT();
        market = new TokenToNFT(address(token), address(nft));
        // NFT mint sirf owner kar sakta hai, aur market ko mint karna hai,
        // is liye NFT ki ownership market ko de di
        nft.transferOwnership(address(market));
        token.mint(alice, 100 * 10**18);
    }

    function testBuyNFT() public {
        vm.prank(alice);
        token.approve(address(market), 5 * 10**18);
        vm.prank(alice);
        market.buyNFT();
        assertEq(nft.ownerOf(0), alice);
        assertEq(token.balanceOf(address(market)), 5 * 10**18);
        assertEq(token.balanceOf(alice), 95 * 10**18);
    }

    function testBuyWithoutApprovalReverts() public {
        vm.prank(alice);
        vm.expectRevert();
        market.buyNFT();
    }

    function testWithdrawTokens() public {
        vm.prank(alice);
        token.approve(address(market), 5 * 10**18);
        vm.prank(alice);
        market.buyNFT();
        market.withdrawTokens();
        assertEq(token.balanceOf(address(this)), 5 * 10**18);
        assertEq(token.balanceOf(address(market)), 0);
    }

    function testOnlyOwnerCanWithdraw() public {
        vm.prank(alice);
        vm.expectRevert("Only owner");
        market.withdrawTokens();
    }
}
