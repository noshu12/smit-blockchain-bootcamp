// SPDX-License-Identifier: MIT
pragma solidity ^0.8.38;

import "forge-std/Test.sol";
import "../src/WETH.sol";

contract WETHTest is Test {
    WETH public weth;
    address public alice;
    address public bob;

    function setUp() public {
        weth = new WETH();
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    /// @notice Deposit 1 ETH → 1 WETH milta hai, totalSupply bhi 1 hota hai.
    function testDepositMintsOneToOne() public {
        vm.prank(alice);
        weth.deposit{value: 1 ether}();

        assertEq(weth.balanceOf(alice), 1 ether);
        assertEq(weth.totalSupply(), 1 ether);
        assertEq(address(weth).balance, 1 ether);
    }

    /// @notice Poora withdraw: 1 ETH deposit, 1 WETH burn, 1 ETH wapas.
    function testWithdrawReturnsEth() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        uint256 ethBefore = alice.balance;
        weth.withdraw(1 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 0);
        assertEq(weth.totalSupply(), 0);
        assertEq(alice.balance, ethBefore + 1 ether);
        assertEq(address(weth).balance, 0);
    }

    /// @notice PDF ka asal case: aadha unwrap — 1 ETH deposit, 0.4 WETH
    ///         burn, 0.4 ETH wapas, baaki 0.6 WETH rehta hai.
    function testPartialUnwrap() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        uint256 ethBefore = alice.balance;
        weth.withdraw(0.4 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 0.6 ether);
        assertEq(weth.totalSupply(), 0.6 ether);
        assertEq(alice.balance, ethBefore + 0.4 ether);
        assertEq(address(weth).balance, 0.6 ether);
    }

    /// @notice Seedha ETH bhejne par (receive) bhi WETH mint hota hai.
    function testDirectEthSendDeposits() public {
        vm.prank(alice);
        (bool success, ) = address(weth).call{value: 2 ether}("");
        assertTrue(success);

        assertEq(weth.balanceOf(alice), 2 ether);
        assertEq(weth.totalSupply(), 2 ether);
    }

    /// @notice WETH aam ERC-20 ki tarah transfer hota hai.
    function testTransfer() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        weth.transfer(bob, 0.3 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 0.7 ether);
        assertEq(weth.balanceOf(bob), 0.3 ether);
    }

    /// @notice approve + transferFrom kaam karta hai (marketplace jaisi
    ///         contracts isi tarah WETH kharch karti hain).
    function testApproveAndTransferFrom() public {
        vm.prank(alice);
        weth.deposit{value: 1 ether}();

        vm.prank(alice);
        weth.approve(bob, 0.5 ether);
        assertEq(weth.allowance(alice, bob), 0.5 ether);

        vm.prank(bob);
        weth.transferFrom(alice, bob, 0.5 ether);

        assertEq(weth.balanceOf(alice), 0.5 ether);
        assertEq(weth.balanceOf(bob), 0.5 ether);
        assertEq(weth.allowance(alice, bob), 0);
    }

    /// @notice Unlimited approval (type(uint256).max) transferFrom se kam
    ///         nahi hoti — ye WETH9 ka standard pattern hai.
    function testInfiniteApprovalNotReduced() public {
        vm.prank(alice);
        weth.deposit{value: 1 ether}();

        vm.prank(alice);
        weth.approve(bob, type(uint256).max);

        vm.prank(bob);
        weth.transferFrom(alice, bob, 0.5 ether);

        assertEq(weth.allowance(alice, bob), type(uint256).max);
        assertEq(weth.balanceOf(bob), 0.5 ether);
    }

    /// @notice Balance se zyada withdraw revert karta hai.
    function testRevertsWhenWithdrawingMoreThanBalance() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        vm.expectRevert("WETH: insufficient balance");
        weth.withdraw(2 ether);
        vm.stopPrank();
    }

    /// @notice Balance se zyada transfer revert karta hai.
    function testRevertsWhenTransferringMoreThanBalance() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        vm.expectRevert("WETH: insufficient balance");
        weth.transfer(bob, 2 ether);
        vm.stopPrank();
    }
}
