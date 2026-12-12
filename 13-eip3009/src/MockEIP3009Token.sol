// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title MockEIP3009Token
/// @notice Assignment 13 — EIP-3009 transfer with authorization.
/// @notice A local mock of USDC's EIP-3009 behaviour, so the full flow can be
/// @notice tested in Foundry: a token holder signs a transfer off-chain, a
/// @notice second wallet (the relayer) submits it and pays gas, and the
/// @notice authorization works only once (the nonce is marked used).
/// @notice The typehash and domain version mirror real Sepolia USDC
/// @notice (name "USDC" is "MockUSDC" here, version "2", 6 decimals).
contract MockEIP3009Token is ERC20, EIP712 {
    bytes32 private constant TRANSFER_WITH_AUTHORIZATION_TYPEHASH = keccak256(
        "TransferWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)"
    );

    /// @notice authorizer => nonce => true once that nonce has been used.
    mapping(address => mapping(bytes32 => bool)) private _authorizationStates;

    error EIP3009__AuthorizationAlreadyUsed();
    error EIP3009__AuthorizationNotYetValid();
    error EIP3009__AuthorizationExpired();
    error EIP3009__InvalidSignature();

    constructor() ERC20("MockUSDC", "mUSDC") EIP712("MockUSDC", "2") {}

    /// @notice Mint for tests (USDC has 6 decimals).
    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function decimals() public pure override returns (uint8) {
        return 6;
    }

    /// @notice True if this authorizer has already used this nonce.
    function authorizationState(address authorizer, bytes32 nonce)
        external
        view
        returns (bool)
    {
        return _authorizationStates[authorizer][nonce];
    }

    /// @notice The EIP-712 digest of a transfer authorization. The holder
    /// @notice signs this digest off-chain; the relayer submits it on-chain.
    function getTransferAuthorizationHash(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce
    ) public view returns (bytes32) {
        return _hashTypedDataV4(
            keccak256(
                abi.encode(
                    TRANSFER_WITH_AUTHORIZATION_TYPEHASH,
                    from,
                    to,
                    value,
                    validAfter,
                    validBefore,
                    nonce
                )
            )
        );
    }

    /// @notice Executes a signed transfer. Anyone can submit it (usually the
    /// @notice relayer, who pays gas). The holder never sends a transaction.
    function transferWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        bytes calldata signature
    ) external returns (bool) {
        if (_authorizationStates[from][nonce]) {
            revert EIP3009__AuthorizationAlreadyUsed();
        }
        // The validity window needs block.timestamp by design (real USDC
        // does the same); a validator can only shift it by seconds.
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp < validAfter) {
            revert EIP3009__AuthorizationNotYetValid();
        }
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp > validBefore) {
            revert EIP3009__AuthorizationExpired();
        }
        bytes32 digest = getTransferAuthorizationHash(
            from, to, value, validAfter, validBefore, nonce
        );
        address signer = ECDSA.recover(digest, signature);
        if (signer != from) {
            revert EIP3009__InvalidSignature();
        }
        _authorizationStates[from][nonce] = true;
        _transfer(from, to, value);
        return true;
    }
}
