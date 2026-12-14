// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {BridgeToken} from "./BridgeToken.sol";

/// @title CustomBridge
/// @notice A cross-chain bridge built without Chainlink. The same contract is
/// deployed on both chains:
///
/// 1. On the source chain, a user calls `bridgeOut`. Their tokens are burned
///    and a `BridgeOut` event is emitted with a unique transfer ID.
/// 2. An authorized backend (the relayer) watches for `BridgeOut` events.
/// 3. On the destination chain, the relayer calls `bridgeIn` with the same
///    transfer ID, and the matching amount is minted to the recipient.
///
/// Every transfer ID can be processed only once (`processedTransfers`), so a
/// relayed transfer can never be replayed to mint twice.
///
/// Trust model: unlike CCIP, where a decentralized network verifies the
/// message, here one authorized relayer is trusted to relay honestly. That is
/// the trade-off of building the bridge yourself.
contract CustomBridge is Ownable {
    BridgeToken public immutable token;

    /// @notice The authorized backend allowed to call `bridgeIn`.
    address public relayer;

    /// @notice Counts outgoing transfers; makes every transfer ID unique.
    uint256 public nonce;

    /// @notice Destination chains this bridge is allowed to send to.
    mapping(uint256 => bool) public allowlistedDestinationChains;

    /// @notice Transfer IDs already minted on this chain (replay protection).
    mapping(bytes32 => bool) public processedTransfers;

    error CustomBridge__ZeroAddress();
    error CustomBridge__ZeroAmount();
    error CustomBridge__DestinationNotAllowlisted(uint256 chainId);
    error CustomBridge__OnlyRelayer();
    error CustomBridge__TransferAlreadyProcessed(bytes32 transferId);

    event BridgeOut(
        bytes32 indexed transferId,
        address indexed sender,
        address indexed recipient,
        uint256 amount,
        uint256 destinationChainId
    );
    event BridgeIn(bytes32 indexed transferId, address indexed recipient, uint256 amount);
    event RelayerSet(address indexed relayer);
    event DestinationChainAllowlisted(uint256 indexed chainId, bool allowed);

    constructor(address tokenAddress, address relayerAddress) Ownable(msg.sender) {
        if (tokenAddress == address(0) || relayerAddress == address(0)) {
            revert CustomBridge__ZeroAddress();
        }
        token = BridgeToken(tokenAddress);
        relayer = relayerAddress;
    }

    /// @notice Change the authorized relayer. Owner only.
    function setRelayer(address newRelayer) external onlyOwner {
        if (newRelayer == address(0)) revert CustomBridge__ZeroAddress();
        relayer = newRelayer;
        emit RelayerSet(newRelayer);
    }

    /// @notice Allow or disallow a destination chain. Owner only.
    function allowlistDestinationChain(uint256 chainId, bool allowed) external onlyOwner {
        allowlistedDestinationChains[chainId] = allowed;
        emit DestinationChainAllowlisted(chainId, allowed);
    }

    /// @notice Send tokens to another chain: burns them here and emits the
    /// event the relayer picks up. Returns the unique transfer ID.
    function bridgeOut(uint256 destinationChainId, address recipient, uint256 amount)
        external
        returns (bytes32 transferId)
    {
        if (recipient == address(0)) revert CustomBridge__ZeroAddress();
        if (amount == 0) revert CustomBridge__ZeroAmount();
        if (!allowlistedDestinationChains[destinationChainId]) {
            revert CustomBridge__DestinationNotAllowlisted(destinationChainId);
        }

        nonce++;
        transferId = keccak256(abi.encode(block.chainid, address(this), nonce));

        token.burn(msg.sender, amount);

        // forge-lint: disable-next-line(reentrancy-events)
        emit BridgeOut(transferId, msg.sender, recipient, amount, destinationChainId);
    }

    /// @notice Receive tokens from another chain: mints the matching amount.
    /// Only the authorized relayer can call this, and each transfer ID works
    /// exactly once.
    function bridgeIn(bytes32 transferId, address recipient, uint256 amount) external {
        if (msg.sender != relayer) revert CustomBridge__OnlyRelayer();
        if (recipient == address(0)) revert CustomBridge__ZeroAddress();
        if (amount == 0) revert CustomBridge__ZeroAmount();
        if (processedTransfers[transferId]) {
            revert CustomBridge__TransferAlreadyProcessed(transferId);
        }

        // Mark processed BEFORE minting, so the same ID can never mint twice.
        processedTransfers[transferId] = true;
        token.mint(recipient, amount);

        // forge-lint: disable-next-line(reentrancy-events)
        emit BridgeIn(transferId, recipient, amount);
    }
}
