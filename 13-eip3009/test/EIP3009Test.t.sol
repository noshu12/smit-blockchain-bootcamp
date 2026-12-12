// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockEIP3009Token} from "../src/MockEIP3009Token.sol";

contract EIP3009Test is Test {
    MockEIP3009Token public token;

    uint256 private constant HOLDER_KEY = 0xA11CE;
    uint256 private constant RELAYER_KEY = 0xB0B;
    address public holder;
    address public relayer;
    address public recipient = address(0x1234);

    // 10 USDC, 6 decimals — same split as the Sepolia demo (9 to receiver, 1 fee).
    uint256 public constant AMOUNT = 10 * 10 ** 6;
    uint256 public constant RECEIVER_SHARE = 9 * 10 ** 6;
    uint256 public constant RELAYER_FEE = 1 * 10 ** 6;

    function setUp() public {
        holder = vm.addr(HOLDER_KEY);
        relayer = vm.addr(RELAYER_KEY);
        token = new MockEIP3009Token();
        token.mint(holder, 100 * 10 ** 6); // holder starts with 100 USDC
    }

    /// @notice Signs a transfer authorization the way the holder's wallet
    /// @notice would: sign the EIP-712 digest, off-chain, no gas.
    function _signAuthorization(
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        uint256 key
    ) internal view returns (bytes memory) {
        bytes32 digest = token.getTransferAuthorizationHash(
            holder, to, value, validAfter, validBefore, nonce
        );
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, digest);
        return abi.encodePacked(r, s, v);
    }

    function testRelayerSubmitsSignedAuthorization() public {
        bytes32 nonce = bytes32(uint256(1));
        uint256 validAfter = 0;
        uint256 validBefore = block.timestamp + 3600;
        bytes memory sig = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, HOLDER_KEY
        );

        // The RELAYER submits it and pays gas — the holder sends no transaction.
        vm.prank(relayer);
        bool ok = token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );

        assertTrue(ok);
        assertEq(token.balanceOf(recipient), RECEIVER_SHARE);
        assertEq(token.balanceOf(holder), 100 * 10 ** 6 - RECEIVER_SHARE);
        assertTrue(token.authorizationState(holder, nonce));
    }

    function testAuthorizationWorksOnlyOnce() public {
        bytes32 nonce = bytes32(uint256(2));
        uint256 validAfter = 0;
        uint256 validBefore = block.timestamp + 3600;
        bytes memory sig = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, HOLDER_KEY
        );

        vm.prank(relayer);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );

        // Same authorization again — the nonce is already used, it reverts.
        vm.prank(relayer);
        vm.expectRevert(MockEIP3009Token.EIP3009__AuthorizationAlreadyUsed.selector);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );
    }

    function testWrongSignerReverts() public {
        bytes32 nonce = bytes32(uint256(3));
        uint256 validAfter = 0;
        uint256 validBefore = block.timestamp + 3600;
        // Signed by the relayer, not the holder.
        bytes memory sig = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, RELAYER_KEY
        );

        vm.prank(relayer);
        vm.expectRevert(MockEIP3009Token.EIP3009__InvalidSignature.selector);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );
    }

    function testExpiredAuthorizationReverts() public {
        bytes32 nonce = bytes32(uint256(4));
        uint256 validAfter = 0;
        // Fixed window (Foundry starts at timestamp 1), so no
        // block.timestamp read is needed before the warp.
        uint256 validBefore = 3600;
        bytes memory sig = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, HOLDER_KEY
        );

        // Move past the validity window, then submit.
        vm.warp(validBefore + 1);
        vm.prank(relayer);
        vm.expectRevert(MockEIP3009Token.EIP3009__AuthorizationExpired.selector);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );
    }

    function testNotYetValidAuthorizationReverts() public {
        bytes32 nonce = bytes32(uint256(5));
        uint256 validAfter = block.timestamp + 3600;
        uint256 validBefore = block.timestamp + 7200;
        bytes memory sig = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, HOLDER_KEY
        );

        // Too early — validAfter has not arrived yet.
        vm.prank(relayer);
        vm.expectRevert(MockEIP3009Token.EIP3009__AuthorizationNotYetValid.selector);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce, sig
        );
    }

    function testRelayerFeeSecondAuthorization() public {
        // The Sepolia demo splits 10 USDC into two authorizations:
        // 9 to the receiver, 1 to the relayer as a fee.
        uint256 validAfter = 0;
        uint256 validBefore = block.timestamp + 3600;

        bytes32 nonce1 = bytes32(uint256(6));
        bytes memory sig1 = _signAuthorization(
            recipient, RECEIVER_SHARE, validAfter, validBefore, nonce1, HOLDER_KEY
        );
        vm.prank(relayer);
        token.transferWithAuthorization(
            holder, recipient, RECEIVER_SHARE, validAfter, validBefore, nonce1, sig1
        );

        bytes32 nonce2 = bytes32(uint256(7));
        bytes memory sig2 = _signAuthorization(
            relayer, RELAYER_FEE, validAfter, validBefore, nonce2, HOLDER_KEY
        );
        vm.prank(relayer);
        token.transferWithAuthorization(
            holder, relayer, RELAYER_FEE, validAfter, validBefore, nonce2, sig2
        );

        assertEq(token.balanceOf(recipient), RECEIVER_SHARE);
        assertEq(token.balanceOf(relayer), RELAYER_FEE);
        assertEq(token.balanceOf(holder), 100 * 10 ** 6 - AMOUNT);
    }
}
