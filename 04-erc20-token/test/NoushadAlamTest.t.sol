// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "forge-std/Test.sol";
import "../src/NoushadAlam.sol";

contract NoushadAlamTest is Test {
    NoushadAlam public token;
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);

    function setUp() public {
        token = new NoushadAlam();
    }

    function testNameAndSymbol() public view {
        assertEq(token.name(), "NoushadAlam");
        assertEq(token.symbol(), "NALAM");
        assertEq(uint256(token.decimals()), 18);
    }

    function testMint() public {
        token.mint(alice, 100 ether);
        assertEq(token.balanceOf(alice), 100 ether);
    }

    function testTransfer() public {
        token.mint(alice, 100 ether);
        vm.prank(alice);
        token.transfer(bob, 40 ether);
        assertEq(token.balanceOf(bob), 40 ether);
        assertEq(token.balanceOf(alice), 60 ether);
    }

    function testApproveAndTransferFrom() public {
        token.mint(alice, 100 ether);
        vm.prank(alice);
        token.approve(bob, 50 ether);
        vm.prank(bob);
        token.transferFrom(alice, bob, 50 ether);
        assertEq(token.balanceOf(bob), 50 ether);
        assertEq(token.allowance(alice, bob), 0);
    }

    function testOnlyOwnerCanMint() public {
        vm.prank(alice);
        vm.expectRevert();
        token.mint(alice, 1 ether);
    }
}
