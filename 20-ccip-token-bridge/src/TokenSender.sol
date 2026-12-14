// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {IRouterClient} from "@chainlink/contracts/src/v0.8/ccip/interfaces/IRouterClient.sol";
import {Client} from "@chainlink/contracts/src/v0.8/ccip/libraries/Client.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title TokenSender
/// @notice Sends ERC-20 tokens from this chain to a receiver on another chain
///         using Chainlink CCIP. CCIP fees are paid in LINK.
/// @dev Deployed on the SOURCE chain (Ethereum Sepolia in this assignment).
///      The contract must hold the tokens to send and enough LINK for fees.
contract TokenSender is Ownable {
    using SafeERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error DestinationChainNotAllowlisted(uint64 destinationChainSelector);
    error NotEnoughBalance(uint256 currentBalance, uint256 calculatedFees);
    error NothingToWithdraw();
    error FailedToWithdrawEth(address owner, address target, uint256 value);
    error NotZeroAddress();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event TokensTransferred(
        bytes32 indexed messageId,
        uint64 indexed destinationChainSelector,
        address receiver,
        address token,
        uint256 tokenAmount,
        address feeToken,
        uint256 fees
    );
    event DestinationChainAllowlisted(uint64 indexed destinationChainSelector, bool allowed);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    IRouterClient private immutable i_router;
    IERC20 private immutable i_linkToken;

    /// @notice Destination chains this contract is allowed to send to.
    mapping(uint64 destinationChainSelector => bool allowed) public allowlistedChains;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @param router The CCIP router address on this chain.
    /// @param link The LINK token address on this chain.
    constructor(address router, address link) Ownable(msg.sender) {
        if (router == address(0) || link == address(0)) revert NotZeroAddress();
        i_router = IRouterClient(router);
        i_linkToken = IERC20(link);
    }

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Allow or disallow sending to a destination chain.
    /// @param destinationChainSelector The CCIP chain selector of the destination chain.
    /// @param allowed True to allow, false to disallow.
    function allowlistDestinationChain(uint64 destinationChainSelector, bool allowed) external onlyOwner {
        allowlistedChains[destinationChainSelector] = allowed;
        emit DestinationChainAllowlisted(destinationChainSelector, allowed);
    }

    /// @notice Send tokens to a receiver on another chain, paying CCIP fees in LINK.
    /// @param destinationChainSelector The CCIP chain selector of the destination chain.
    /// @param receiver The address receiving the tokens on the destination chain.
    /// @param token The token address on THIS chain.
    /// @param amount The amount of tokens to send.
    /// @return messageId The CCIP message ID, used to trace the transfer.
    function sendTokensPayLINK(uint64 destinationChainSelector, address receiver, address token, uint256 amount)
        external
        onlyOwner
        returns (bytes32 messageId)
    {
        if (!allowlistedChains[destinationChainSelector]) {
            revert DestinationChainNotAllowlisted(destinationChainSelector);
        }
        if (receiver == address(0) || token == address(0)) revert NotZeroAddress();

        // Build the CCIP message: tokens only, no extra data payload.
        Client.EVMTokenAmount[] memory tokenAmounts = new Client.EVMTokenAmount[](1);
        tokenAmounts[0] = Client.EVMTokenAmount({token: token, amount: amount});

        Client.EVM2AnyMessage memory evm2AnyMessage = Client.EVM2AnyMessage({
            receiver: abi.encode(receiver),
            data: "",
            tokenAmounts: tokenAmounts,
            feeToken: address(i_linkToken),
            extraArgs: Client._argsToBytes(
                Client.EVMExtraArgsV2({gasLimit: 200_000, allowOutOfOrderExecution: true})
            )
        });

        // Ask the router what this message costs, in LINK.
        uint256 fees = i_router.getFee(destinationChainSelector, evm2AnyMessage);

        if (fees > i_linkToken.balanceOf(address(this))) {
            revert NotEnoughBalance(i_linkToken.balanceOf(address(this)), fees);
        }

        // Approve the router to take the fee and the tokens.
        i_linkToken.forceApprove(address(i_router), fees);
        IERC20(token).forceApprove(address(i_router), amount);

        // Send the message. The router burns/locks the tokens on this chain;
        // CCIP mints/releases them to the receiver on the destination chain.
        messageId = i_router.ccipSend(destinationChainSelector, evm2AnyMessage);

        // The event must come after ccipSend because it carries the message ID.
        // Safe here: onlyOwner function, trusted CCIP router, and no state is
        // written after the external call.
        // forge-lint: disable-next-line(reentrancy-events)
        emit TokensTransferred(messageId, destinationChainSelector, receiver, token, amount, address(i_linkToken), fees);
    }

    /// @notice Rescue ERC-20 tokens held by this contract.
    /// @param beneficiary The address to send the tokens to.
    /// @param token The token to withdraw.
    function withdrawToken(address beneficiary, address token) external onlyOwner {
        if (beneficiary == address(0) || token == address(0)) revert NotZeroAddress();
        uint256 amount = IERC20(token).balanceOf(address(this));
        if (amount == 0) revert NothingToWithdraw();
        IERC20(token).safeTransfer(beneficiary, amount);
    }

    /// @notice Rescue ETH held by this contract.
    /// @param beneficiary The address to send the ETH to.
    function withdraw(address beneficiary) external onlyOwner {
        if (beneficiary == address(0)) revert NotZeroAddress();
        uint256 amount = address(this).balance;
        if (amount == 0) revert NothingToWithdraw();
        (bool sent,) = beneficiary.call{value: amount}("");
        if (!sent) revert FailedToWithdrawEth(msg.sender, beneficiary, amount);
    }

    /// @notice The CCIP router this contract sends through.
    function getRouter() external view returns (address) {
        return address(i_router);
    }

    /// @notice The LINK token used to pay CCIP fees.
    function getLinkToken() external view returns (address) {
        return address(i_linkToken);
    }

    receive() external payable {}
}
