// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/NoushadNFT.sol";

contract NoushadNFTTest is Test {
    NoushadNFT public nft;
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);

    function setUp() public {
        nft = new NoushadNFT();
    }

    function testNameAndSymbol() public view {
        assertEq(nft.name(), "NoushadNFT");
        assertEq(nft.symbol(), "NNFT");
    }

    function testMintTwoNFTs() public {
        uint256 id0 = nft.mint(alice);
        uint256 id1 = nft.mint(alice);
        assertEq(id0, 0);
        assertEq(id1, 1);
        assertEq(nft.ownerOf(0), alice);
        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.balanceOf(alice), 2);
    }

    function testTransfer() public {
        nft.mint(alice);
        nft.mint(alice);
        vm.prank(alice);
        nft.transferFrom(alice, bob, 0);
        assertEq(nft.ownerOf(0), bob);
        assertEq(nft.ownerOf(1), alice);
    }

    function testOnlyOwnerCanMint() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.mint(alice);
    }
}
