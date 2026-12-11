// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title EIP191Signature
/// @notice EIP-191 signed data standard: sign a message off-chain with the
/// "\x19Ethereum Signed Message" prefix, recover the signer on-chain with ecrecover.
/// @dev Signature format: r (32 bytes) + s (32 bytes) + v (1 byte) = 65 bytes total.
contract EIP191Signature {
    /// @notice EIP-191 hash of a message hash: prefix + 32-byte hash, then keccak256.
    /// @dev The prefix stops a signed message from ever being replayed as a transaction.
    function getEthSignedMessageHash(bytes32 _messageHash) public pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", _messageHash));
    }

    /// @notice Recover the signer address from an EIP-191 signed message hash + signature.
    function recoverSigner(bytes32 _ethSignedMessageHash, bytes memory _signature)
        public
        pure
        returns (address)
    {
        (bytes32 r, bytes32 s, uint8 v) = splitSignature(_signature);
        return ecrecover(_ethSignedMessageHash, v, r, s);
    }

    /// @notice Split a 65-byte signature into r, s, v.
    function splitSignature(bytes memory _sig)
        public
        pure
        returns (bytes32 r, bytes32 s, uint8 v)
    {
        require(_sig.length == 65, "invalid signature length");
        assembly {
            r := mload(add(_sig, 32))
            s := mload(add(_sig, 64))
            v := byte(0, mload(add(_sig, 96)))
        }
    }
}
