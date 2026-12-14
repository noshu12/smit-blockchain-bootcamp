// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {IRouterClient} from "@chainlink/contracts/src/v0.8/ccip/interfaces/IRouterClient.sol";
import {IAny2EVMMessageReceiver} from "@chainlink/contracts/src/v0.8/ccip/interfaces/IAny2EVMMessageReceiver.sol";
import {Client} from "@chainlink/contracts/src/v0.8/ccip/libraries/Client.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title MockCCIPRouter
/// @notice A local stand-in for the CCIP router, used only in unit tests.
/// @dev One mock plays both chains: ccipSend pulls the fee and tokens from the
///      sender (like the source-chain router burning/locking them), and
///      deliverLastMessage hands the tokens to the receiver and calls
///      ccipReceive (like the destination-chain router minting/releasing them).
contract MockCCIPRouter is IRouterClient {
    using SafeERC20 for IERC20;

    /// @notice Fixed mock CCIP fee, charged in the message fee token.
    uint256 public constant MOCK_FEE = 0.1 ether;

    uint256 private s_nonce;
    bytes32 private s_lastMessageId;
    address private s_lastSender;
    address private s_lastReceiver;
    address private s_lastToken;
    uint256 private s_lastAmount;

    function isChainSupported(uint64) external pure returns (bool supported) {
        return true;
    }

    function getFee(uint64, Client.EVM2AnyMessage memory) external pure returns (uint256 fee) {
        return MOCK_FEE;
    }

    function ccipSend(uint64 destinationChainSelector, Client.EVM2AnyMessage calldata message)
        external
        payable
        returns (bytes32 messageId)
    {
        // Pull the fee, like the real router does.
        if (message.feeToken != address(0)) {
            IERC20(message.feeToken).safeTransferFrom(msg.sender, address(this), MOCK_FEE);
        }
        // Pull the tokens being bridged, like the real router/token pool does.
        for (uint256 i = 0; i < message.tokenAmounts.length; i++) {
            IERC20(message.tokenAmounts[i].token)
                .safeTransferFrom(msg.sender, address(this), message.tokenAmounts[i].amount);
        }

        messageId = keccak256(abi.encode(destinationChainSelector, message.receiver, s_nonce));
        s_nonce++;

        s_lastMessageId = messageId;
        s_lastSender = msg.sender;
        s_lastReceiver = abi.decode(message.receiver, (address));
        s_lastToken = message.tokenAmounts[0].token;
        s_lastAmount = message.tokenAmounts[0].amount;
    }

    /// @notice Simulate CCIP delivering the last sent message on the destination chain.
    /// @param sourceChainSelector The selector the message is reported as coming from.
    function deliverLastMessage(uint64 sourceChainSelector) external {
        // Tokens arrive at the receiver first, then ccipReceive is called,
        // exactly like real CCIP execution.
        IERC20(s_lastToken).safeTransfer(s_lastReceiver, s_lastAmount);

        Client.EVMTokenAmount[] memory destTokenAmounts = new Client.EVMTokenAmount[](1);
        destTokenAmounts[0] = Client.EVMTokenAmount({token: s_lastToken, amount: s_lastAmount});

        Client.Any2EVMMessage memory message = Client.Any2EVMMessage({
            messageId: s_lastMessageId,
            sourceChainSelector: sourceChainSelector,
            sender: abi.encode(s_lastSender),
            data: "",
            destTokenAmounts: destTokenAmounts
        });

        IAny2EVMMessageReceiver(s_lastReceiver).ccipReceive(message);
    }
}
