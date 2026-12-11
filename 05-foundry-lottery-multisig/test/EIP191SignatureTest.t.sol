// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EIP191Signature} from "../src/EIP191Signature.sol";

/// @notice EIP-191 tests: sign a message off-chain, recover the signer on-chain.
/// @dev Run from 05-foundry-lottery-multisig: forge test --match-contract EIP191SignatureTest -vv
contract EIP191SignatureTest is Test {
    EIP191Signature public sig;

    uint256 internal signerKey = 0xA11CE;
    address internal signer;

    function setUp() public {
        sig = new EIP191Signature();
        signer = vm.addr(signerKey);
    }

    /// @notice A signature over the EIP-191 hash must recover the signer.
    function testRecoverSigner() public view {
        bytes32 messageHash = keccak256("Hello EIP-191");
        bytes32 ethSignedMessageHash = sig.getEthSignedMessageHash(messageHash);

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, ethSignedMessageHash);
        bytes memory signature = abi.encodePacked(r, s, v);

        assertEq(signature.length, 65);
        address recovered = sig.recoverSigner(ethSignedMessageHash, signature);
        assertEq(recovered, signer);
    }

    /// @notice The same signature over a different message must NOT recover the signer.
    function testWrongMessageDoesNotRecoverSigner() public view {
        bytes32 messageHash = keccak256("Hello EIP-191");
        bytes32 ethSignedMessageHash = sig.getEthSignedMessageHash(messageHash);

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, ethSignedMessageHash);
        bytes memory signature = abi.encodePacked(r, s, v);

        bytes32 otherHash = sig.getEthSignedMessageHash(keccak256("Different message"));
        address recovered = sig.recoverSigner(otherHash, signature);
        assertTrue(recovered != signer);
    }
}
