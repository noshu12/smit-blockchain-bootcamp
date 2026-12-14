// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Client} from "@chainlink/contracts/src/v0.8/ccip/libraries/Client.sol";
import {CCIPReceiver} from "@chainlink/contracts/src/v0.8/ccip/applications/CCIPReceiver.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title TokenReceiver
/// @notice Receives ERC-20 tokens sent from another chain using Chainlink CCIP.
/// @dev Deployed on the DESTINATION chain (Avalanche Fuji in this assignment).
///      CCIP mints/releases the tokens to this contract, then calls ccipReceive.
///      Only allowlisted source chains and senders are accepted.
contract TokenReceiver is CCIPReceiver, Ownable {
    using SafeERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error SourceChainNotAllowlisted(uint64 sourceChainSelector);
    error SenderNotAllowlisted(address sender);
    error NothingToWithdraw();
    error NotZeroAddress();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event MessageReceived(
        bytes32 indexed messageId,
        uint64 indexed sourceChainSelector,
        address sender,
        address token,
        uint256 tokenAmount
    );
    event SourceChainAllowlisted(uint64 indexed sourceChainSelector, bool allowed);
    event SenderAllowlisted(address indexed sender, bool allowed);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    /// @notice Source chains this contract accepts messages from.
    mapping(uint64 sourceChainSelector => bool allowed) public allowlistedSourceChains;
    /// @notice Sender contracts this contract accepts messages from.
    mapping(address sender => bool allowed) public allowlistedSenders;

    bytes32 private s_lastReceivedMessageId;
    address private s_lastReceivedTokenAddress;
    uint256 private s_lastReceivedTokenAmount;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @param router The CCIP router address on this chain.
    constructor(address router) CCIPReceiver(router) Ownable(msg.sender) {}

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Allow or disallow messages from a source chain.
    /// @param sourceChainSelector The CCIP chain selector of the source chain.
    /// @param allowed True to allow, false to disallow.
    function allowlistSourceChain(uint64 sourceChainSelector, bool allowed) external onlyOwner {
        allowlistedSourceChains[sourceChainSelector] = allowed;
        emit SourceChainAllowlisted(sourceChainSelector, allowed);
    }

    /// @notice Allow or disallow messages from a sender contract.
    /// @param sender The sender contract address on the source chain.
    /// @param allowed True to allow, false to disallow.
    function allowlistSender(address sender, bool allowed) external onlyOwner {
        if (sender == address(0)) revert NotZeroAddress();
        allowlistedSenders[sender] = allowed;
        emit SenderAllowlisted(sender, allowed);
    }

    /// @notice Details of the last message received through CCIP.
    /// @return messageId The CCIP message ID of the last transfer.
    /// @return tokenAddress The token received (destination-chain representation).
    /// @return tokenAmount The amount received.
    function getLastReceivedMessageDetails()
        external
        view
        returns (bytes32 messageId, address tokenAddress, uint256 tokenAmount)
    {
        return (s_lastReceivedMessageId, s_lastReceivedTokenAddress, s_lastReceivedTokenAmount);
    }

    /// @notice Withdraw received ERC-20 tokens from this contract.
    /// @param beneficiary The address to send the tokens to.
    /// @param token The token to withdraw.
    function withdrawToken(address beneficiary, address token) external onlyOwner {
        if (beneficiary == address(0) || token == address(0)) revert NotZeroAddress();
        uint256 amount = IERC20(token).balanceOf(address(this));
        if (amount == 0) revert NothingToWithdraw();
        IERC20(token).safeTransfer(beneficiary, amount);
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @dev Called by the CCIP router (through ccipReceive) after the tokens
    ///      have been minted/released to this contract.
    function _ccipReceive(Client.Any2EVMMessage memory message) internal override {
        if (!allowlistedSourceChains[message.sourceChainSelector]) {
            revert SourceChainNotAllowlisted(message.sourceChainSelector);
        }
        address sender = abi.decode(message.sender, (address));
        if (!allowlistedSenders[sender]) revert SenderNotAllowlisted(sender);

        s_lastReceivedMessageId = message.messageId;
        s_lastReceivedTokenAddress = message.destTokenAmounts[0].token;
        s_lastReceivedTokenAmount = message.destTokenAmounts[0].amount;

        emit MessageReceived(
            message.messageId,
            message.sourceChainSelector,
            sender,
            message.destTokenAmounts[0].token,
            message.destTokenAmounts[0].amount
        );
    }
}
