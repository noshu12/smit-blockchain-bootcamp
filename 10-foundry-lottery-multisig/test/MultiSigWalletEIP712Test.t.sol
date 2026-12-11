// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MultiSigWalletEIP712} from "../src/MultiSigWalletEIP712.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract MultiSigWalletEIP712Test is Test {
    MultiSigWalletEIP712 public wallet;
    MockUSDC public usdc;

    // Anvil default keys 1 & 2 (public), plus simple test keys for owner 3 / stranger
    uint256 constant OWNER1_KEY =
        0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    uint256 constant OWNER2_KEY =
        0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d;
    uint256 constant OWNER3_KEY =
        0x1111111111111111111111111111111111111111111111111111111111111111;
    uint256 constant STRANGER_KEY =
        0x2222222222222222222222222222222222222222222222222222222222222222;

    address owner1;
    address owner2;
    address owner3;
    address receiver;

    function setUp() public {
        owner1 = vm.addr(OWNER1_KEY);
        owner2 = vm.addr(OWNER2_KEY);
        owner3 = vm.addr(OWNER3_KEY);
        receiver = address(0x1234567890123456789012345678901234567890);

        address[] memory owners = new address[](3);
        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;
        wallet = new MultiSigWalletEIP712(owners, 2);

        usdc = new MockUSDC();
        vm.deal(address(wallet), 10 ether);
        usdc.mint(address(wallet), 1000 * 1e6);
    }

    function _signatures(address to, uint256 value, bytes memory data, uint256 txNonce, uint256[] memory keys)
        internal
        view
        returns (bytes[] memory)
    {
        bytes32 digest = wallet.getTransactionHash(to, value, data, txNonce);
        bytes[] memory sigs = new bytes[](keys.length);
        for (uint256 i = 0; i < keys.length; i++) {
            (uint8 v, bytes32 r, bytes32 s) = vm.sign(keys[i], digest);
            sigs[i] = abi.encodePacked(r, s, v);
        }
        return sigs;
    }

    function _keys(uint256 a, uint256 b) internal pure returns (uint256[] memory) {
        uint256[] memory keys = new uint256[](2);
        keys[0] = a;
        keys[1] = b;
        return keys;
    }

    function testExecuteETHWithTwoSignatures() public {
        bytes memory data = "";
        bytes[] memory sigs = _signatures(receiver, 1 ether, data, 0, _keys(OWNER1_KEY, OWNER2_KEY));

        wallet.executeTransaction(receiver, 1 ether, data, sigs);

        assertEq(receiver.balance, 1 ether);
        assertEq(wallet.nonce(), 1);
    }

    function testCannotExecuteWithOneSignature() public {
        bytes memory data = "";
        uint256[] memory keys = new uint256[](1);
        keys[0] = OWNER1_KEY;
        bytes[] memory sigs = _signatures(receiver, 1 ether, data, 0, keys);

        vm.expectRevert("not enough signatures");
        wallet.executeTransaction(receiver, 1 ether, data, sigs);
    }

    function testNonOwnerSignatureReverts() public {
        bytes memory data = "";
        bytes[] memory sigs = _signatures(receiver, 1 ether, data, 0, _keys(OWNER1_KEY, STRANGER_KEY));

        vm.expectRevert("signature not from owner");
        wallet.executeTransaction(receiver, 1 ether, data, sigs);
    }

    function testDuplicateSignatureReverts() public {
        bytes memory data = "";
        bytes[] memory sigs = _signatures(receiver, 1 ether, data, 0, _keys(OWNER1_KEY, OWNER1_KEY));

        vm.expectRevert("duplicate signature");
        wallet.executeTransaction(receiver, 1 ether, data, sigs);
    }

    function testReplayReverts() public {
        bytes memory data = "";
        bytes[] memory sigs = _signatures(receiver, 1 ether, data, 0, _keys(OWNER1_KEY, OWNER2_KEY));

        wallet.executeTransaction(receiver, 1 ether, data, sigs);

        // Same signatures again — nonce moved to 1, so the digest no longer matches
        vm.expectRevert("signature not from owner");
        wallet.executeTransaction(receiver, 1 ether, data, sigs);
    }

    function testExecuteTokenTransfer() public {
        bytes memory data = abi.encodeCall(MockUSDC.transfer, (receiver, 100 * 1e6));
        bytes[] memory sigs = _signatures(address(usdc), 0, data, 0, _keys(OWNER1_KEY, OWNER2_KEY));

        wallet.executeTransaction(address(usdc), 0, data, sigs);

        assertEq(usdc.balanceOf(receiver), 100 * 1e6);
        assertEq(usdc.balanceOf(address(wallet)), 900 * 1e6);
    }
}