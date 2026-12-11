// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title MultiSigWalletEIP712
/// @notice 2-of-3 multi-sig wallet where owners sign OFF-CHAIN (EIP-712)
/// and anyone can execute once enough valid signatures are provided.
contract MultiSigWalletEIP712 is EIP712 {
    event Deposit(address indexed sender, uint256 amount, uint256 balance);
    event ExecuteTransaction(
        address indexed executor,
        uint256 indexed nonce,
        address indexed to,
        uint256 value
    );

    bytes32 public constant TRANSACTION_TYPEHASH =
        keccak256("Transaction(address to,uint256 value,bytes data,uint256 nonce)");

    address[] public owners;
    mapping(address => bool) public isOwner;
    uint256 public numConfirmationsRequired;
    uint256 public nonce;

    constructor(address[] memory _owners, uint256 _numConfirmationsRequired)
        EIP712("MultiSigWallet", "1")
    {
        require(_owners.length > 0, "owners required");
        require(
            _numConfirmationsRequired > 0 && _numConfirmationsRequired <= _owners.length,
            "invalid number of required confirmations"
        );

        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            // forge-lint: disable-next-line(require-revert-in-loop)
            require(owner != address(0), "invalid owner");
            // forge-lint: disable-next-line(require-revert-in-loop)
            require(!isOwner[owner], "owner not unique");
            isOwner[owner] = true;
            owners.push(owner);
        }
        numConfirmationsRequired = _numConfirmationsRequired;
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value, address(this).balance);
    }

    /// @notice The EIP-712 digest owners must sign for a transaction.
    function getTransactionHash(address _to, uint256 _value, bytes calldata _data, uint256 _nonce)
        public
        view
        returns (bytes32)
    {
        return
            _hashTypedDataV4(
                keccak256(abi.encode(TRANSACTION_TYPEHASH, _to, _value, keccak256(_data), _nonce))
            );
    }

    /// @notice Execute a transaction with off-chain owner signatures.
    /// Anyone can call this — the signatures ARE the authorization.
    function executeTransaction(
        address _to,
        uint256 _value,
        bytes calldata _data,
        bytes[] calldata _signatures
    ) public {
        require(_to != address(0), "invalid to");
        require(_signatures.length >= numConfirmationsRequired, "not enough signatures");

        bytes32 digest = getTransactionHash(_to, _value, _data, nonce);

        address[] memory seen = new address[](_signatures.length);
        uint256 validCount = 0;
        for (uint256 i = 0; i < _signatures.length; i++) {
            address signer = ECDSA.recover(digest, _signatures[i]);
            // forge-lint: disable-next-line(require-revert-in-loop)
            require(isOwner[signer], "signature not from owner");
            for (uint256 j = 0; j < validCount; j++) {
                // forge-lint: disable-next-line(require-revert-in-loop)
                require(seen[j] != signer, "duplicate signature");
            }
            seen[validCount] = signer;
            validCount++;
        }
        require(validCount >= numConfirmationsRequired, "not enough valid signatures");

        uint256 currentNonce = nonce;
        nonce++;

        // forge-lint: disable-next-line(reentrancy-events)
        emit ExecuteTransaction(msg.sender, currentNonce, _to, _value);

        // forge-lint: disable-next-line(arbitrary-send-eth)
        (bool success, ) = _to.call{value: _value}(_data);
        require(success, "tx failed");
    }

    function getOwners() public view returns (address[] memory) {
        return owners;
    }
}