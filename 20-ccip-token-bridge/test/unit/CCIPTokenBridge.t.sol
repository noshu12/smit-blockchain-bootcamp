// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {TokenSender} from "../../src/TokenSender.sol";
import {TokenReceiver} from "../../src/TokenReceiver.sol";
import {MockCCIPRouter} from "../../src/mocks/MockCCIPRouter.sol";
import {ERC20Mock} from "../../src/mocks/ERC20Mock.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @notice Unit tests for the CCIP token bridge.
/// @dev One MockCCIPRouter plays both chains locally: the sender sends
///      Sepolia -> Fuji, then the mock delivers the message to the receiver.
contract CCIPTokenBridgeTest is Test {
    uint64 public constant SEPOLIA_SELECTOR = 16015286601757825753;
    uint64 public constant FUJI_SELECTOR = 14767482510784806043;
    uint256 public constant SEND_AMOUNT = 1 ether;
    uint256 public constant STARTING_BALANCE = 10 ether;

    MockCCIPRouter public router;
    ERC20Mock public link;
    ERC20Mock public ccipBnM;
    TokenSender public sender;
    TokenReceiver public receiver;

    address public stranger = makeAddr("stranger");

    function setUp() public {
        router = new MockCCIPRouter();
        link = new ERC20Mock("Chainlink Token", "LINK");
        ccipBnM = new ERC20Mock("CCIP-BnM", "CCIP-BnM");
        sender = new TokenSender(address(router), address(link));
        receiver = new TokenReceiver(address(router));

        // Sender may send to Fuji; receiver accepts from Sepolia + this sender.
        sender.allowlistDestinationChain(FUJI_SELECTOR, true);
        receiver.allowlistSourceChain(SEPOLIA_SELECTOR, true);
        receiver.allowlistSender(address(sender), true);

        // Fund the sender contract with tokens to bridge and LINK for fees.
        ccipBnM.mint(address(sender), STARTING_BALANCE);
        link.mint(address(sender), STARTING_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                                SENDING
    //////////////////////////////////////////////////////////////*/
    function testSendTokensPayLINK() public {
        bytes32 messageId = sender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);

        assertTrue(messageId != bytes32(0));
        // Tokens and fee left the sender and are held by the router.
        assertEq(ccipBnM.balanceOf(address(sender)), STARTING_BALANCE - SEND_AMOUNT);
        assertEq(link.balanceOf(address(sender)), STARTING_BALANCE - router.MOCK_FEE());
        assertEq(ccipBnM.balanceOf(address(router)), SEND_AMOUNT);
        assertEq(link.balanceOf(address(router)), router.MOCK_FEE());
    }

    function testRevertWhenDestinationChainNotAllowlisted() public {
        vm.expectRevert(
            abi.encodeWithSelector(TokenSender.DestinationChainNotAllowlisted.selector, SEPOLIA_SELECTOR)
        );
        sender.sendTokensPayLINK(SEPOLIA_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);
    }

    function testRevertWhenNotEnoughLinkForFees() public {
        // A fresh sender with tokens but no LINK cannot pay the CCIP fee.
        TokenSender poorSender = new TokenSender(address(router), address(link));
        poorSender.allowlistDestinationChain(FUJI_SELECTOR, true);
        ccipBnM.mint(address(poorSender), STARTING_BALANCE);

        vm.expectRevert(
            abi.encodeWithSelector(TokenSender.NotEnoughBalance.selector, 0, router.MOCK_FEE())
        );
        poorSender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);
    }

    function testOnlyOwnerCanSend() public {
        vm.prank(stranger);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, stranger));
        sender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);
    }

    /*//////////////////////////////////////////////////////////////
                               RECEIVING
    //////////////////////////////////////////////////////////////*/
    function testReceiveTokensAfterDelivery() public {
        bytes32 messageId = sender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);

        // Simulate CCIP delivering the message on Fuji.
        router.deliverLastMessage(SEPOLIA_SELECTOR);

        // Receiver recorded the transfer and holds the tokens.
        (bytes32 receivedMessageId, address receivedToken, uint256 receivedAmount) =
            receiver.getLastReceivedMessageDetails();
        assertEq(receivedMessageId, messageId);
        assertEq(receivedToken, address(ccipBnM));
        assertEq(receivedAmount, SEND_AMOUNT);
        assertEq(ccipBnM.balanceOf(address(receiver)), SEND_AMOUNT);
    }

    function testRevertWhenSourceChainNotAllowlisted() public {
        sender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);

        // Message claims to come from Fuji, which the receiver does not accept.
        vm.expectRevert(abi.encodeWithSelector(TokenReceiver.SourceChainNotAllowlisted.selector, FUJI_SELECTOR));
        router.deliverLastMessage(FUJI_SELECTOR);
    }

    function testRevertWhenSenderNotAllowlisted() public {
        // A second sender contract that the receiver has not allowlisted.
        TokenSender otherSender = new TokenSender(address(router), address(link));
        otherSender.allowlistDestinationChain(FUJI_SELECTOR, true);
        ccipBnM.mint(address(otherSender), STARTING_BALANCE);
        link.mint(address(otherSender), STARTING_BALANCE);

        otherSender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);

        vm.expectRevert(abi.encodeWithSelector(TokenReceiver.SenderNotAllowlisted.selector, address(otherSender)));
        router.deliverLastMessage(SEPOLIA_SELECTOR);
    }

    /*//////////////////////////////////////////////////////////////
                               WITHDRAWING
    //////////////////////////////////////////////////////////////*/
    function testWithdrawReceivedTokens() public {
        sender.sendTokensPayLINK(FUJI_SELECTOR, address(receiver), address(ccipBnM), SEND_AMOUNT);
        router.deliverLastMessage(SEPOLIA_SELECTOR);

        receiver.withdrawToken(address(this), address(ccipBnM));

        assertEq(ccipBnM.balanceOf(address(receiver)), 0);
        assertEq(ccipBnM.balanceOf(address(this)), SEND_AMOUNT);
    }

    function testOnlyOwnerCanAllowlist() public {
        vm.prank(stranger);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, stranger));
        receiver.allowlistSourceChain(FUJI_SELECTOR, true);
    }
}
