// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title EIP712Payment
/// @notice Assignment 12 — EIP-712 typed structured data.
/// @notice A payment message has only a recipient and an amount.
/// @notice The message is signed with an EIP-712 domain that identifies the
/// @notice chain (chainId) and the verifying contract (verifyingContract),
/// @notice and the signature is verified on-chain with ECDSA.recover.
contract EIP712Payment is EIP712 {
    /// @notice The payer — only a signature from this address can execute a payment.
    address public owner;

    /// @notice The payment message: a recipient and an amount. Nothing else.
    struct Payment {
        address to;
        uint256 amount;
    }

    bytes32 private constant PAYMENT_TYPEHASH =
        keccak256("Payment(address to,uint256 amount)");

    event PaymentExecuted(address indexed to, uint256 amount, address indexed signer);

    error EIP712Payment__NotOwner();
    error EIP712Payment__InsufficientBalance();
    error EIP712Payment__ZeroAddress();

    constructor(address _owner) EIP712("EIP712Payment", "1") {
        if (_owner == address(0)) {
            revert EIP712Payment__ZeroAddress();
        }
        owner = _owner;
    }

    /// @notice Lets the contract hold ETH so executePayment can pay it out.
    receive() external payable {}

    /// @notice Returns the EIP-712 digest of a payment message.
    /// @notice _hashTypedDataV4 adds the domain separator, which binds the
    /// @notice digest to this chain (chainId) and this contract (verifyingContract).
    function getPaymentHash(address to, uint256 amount) public view returns (bytes32) {
        return _hashTypedDataV4(keccak256(abi.encode(PAYMENT_TYPEHASH, to, amount)));
    }

    /// @notice Recovers the signer of a payment message. This is the on-chain
    /// @notice verification step the assignment asks for.
    function verifyPayment(address to, uint256 amount, bytes memory signature)
        public
        view
        returns (address)
    {
        bytes32 digest = getPaymentHash(to, amount);
        return ECDSA.recover(digest, signature);
    }

    /// @notice Executes a payment only when the signature is from the owner.
    /// @notice Sends `amount` ETH from this contract to `to`.
    function executePayment(address to, uint256 amount, bytes memory signature) external {
        if (to == address(0)) {
            revert EIP712Payment__ZeroAddress();
        }
        address signer = verifyPayment(to, amount, signature);
        if (signer != owner) {
            revert EIP712Payment__NotOwner();
        }
        if (address(this).balance < amount) {
            revert EIP712Payment__InsufficientBalance();
        }
        emit PaymentExecuted(to, amount, signer);
        // forge-lint: disable-next-line(arbitrary-send-eth)
        (bool success, ) = to.call{value: amount}("");
        require(success, "Transfer failed");
    }
}
