// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {BridgeToken} from "../../src/BridgeToken.sol";
import {CustomBridge} from "../../src/CustomBridge.sol";

/// @notice Two token+bridge pairs simulate the two chains: `source` is where
/// tokens burn, `destination` is where they mint. The test itself plays the
/// relayer backend between them, exactly like relayer/relayer.js does live.
contract CustomBridgeTest is Test {
    uint256 internal constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 internal constant FUJI_CHAIN_ID = 43113;

    BridgeToken internal sourceToken;
    CustomBridge internal sourceBridge;
    BridgeToken internal destToken;
    CustomBridge internal destBridge;

    address internal owner = makeAddr("owner");
    address internal relayer = makeAddr("relayer");
    address internal user = makeAddr("user");
    address internal recipient = makeAddr("recipient");
    address internal stranger = makeAddr("stranger");

    event BridgeOut(
        bytes32 indexed transferId,
        address indexed sender,
        address indexed recipient,
        uint256 amount,
        uint256 destinationChainId
    );
    event BridgeIn(bytes32 indexed transferId, address indexed recipient, uint256 amount);

    function setUp() public {
        vm.startPrank(owner);
        sourceToken = new BridgeToken();
        sourceBridge = new CustomBridge(address(sourceToken), relayer);
        sourceToken.setBridge(address(sourceBridge));
        sourceBridge.allowlistDestinationChain(FUJI_CHAIN_ID, true);

        destToken = new BridgeToken();
        destBridge = new CustomBridge(address(destToken), relayer);
        destToken.setBridge(address(destBridge));
        destBridge.allowlistDestinationChain(SEPOLIA_CHAIN_ID, true);
        vm.stopPrank();

        // Give the user demo tokens on the source chain.
        vm.prank(user);
        sourceToken.faucet();
    }

    /*//////////////////////////////////////////////////////////////
                              BRIDGE OUT
    //////////////////////////////////////////////////////////////*/

    function testBridgeOutBurnsTokensAndEmitsEvent() public {
        uint256 amount = 3 ether;
        bytes32 expectedId = keccak256(abi.encode(block.chainid, address(sourceBridge), uint256(1)));

        vm.expectEmit(true, true, true, true, address(sourceBridge));
        emit BridgeOut(expectedId, user, recipient, amount, FUJI_CHAIN_ID);

        vm.prank(user);
        bytes32 transferId = sourceBridge.bridgeOut(FUJI_CHAIN_ID, recipient, amount);

        assertEq(transferId, expectedId);
        assertEq(sourceToken.balanceOf(user), 7 ether);
        assertEq(sourceToken.totalSupply(), 7 ether);
        assertEq(sourceBridge.nonce(), 1);
    }

    function testBridgeOutRevertsWhenDestinationNotAllowlisted() public {
        vm.prank(user);
        vm.expectRevert(
            abi.encodeWithSelector(CustomBridge.CustomBridge__DestinationNotAllowlisted.selector, uint256(1))
        );
        sourceBridge.bridgeOut(1, recipient, 1 ether);
    }

    function testBridgeOutRevertsOnZeroAmount() public {
        vm.prank(user);
        vm.expectRevert(CustomBridge.CustomBridge__ZeroAmount.selector);
        sourceBridge.bridgeOut(FUJI_CHAIN_ID, recipient, 0);
    }

    function testBridgeOutRevertsOnZeroRecipient() public {
        vm.prank(user);
        vm.expectRevert(CustomBridge.CustomBridge__ZeroAddress.selector);
        sourceBridge.bridgeOut(FUJI_CHAIN_ID, address(0), 1 ether);
    }

    /*//////////////////////////////////////////////////////////////
                               BRIDGE IN
    //////////////////////////////////////////////////////////////*/

    function testBridgeInMintsMatchingAmount() public {
        bytes32 transferId = keccak256("transfer-1");

        vm.expectEmit(true, true, false, true, address(destBridge));
        emit BridgeIn(transferId, recipient, 3 ether);

        vm.prank(relayer);
        destBridge.bridgeIn(transferId, recipient, 3 ether);

        assertEq(destToken.balanceOf(recipient), 3 ether);
        assertTrue(destBridge.processedTransfers(transferId));
    }

    function testBridgeInRevertsOnReplay() public {
        bytes32 transferId = keccak256("transfer-1");

        vm.prank(relayer);
        destBridge.bridgeIn(transferId, recipient, 3 ether);

        // The same transfer ID can never mint twice.
        vm.prank(relayer);
        vm.expectRevert(
            abi.encodeWithSelector(CustomBridge.CustomBridge__TransferAlreadyProcessed.selector, transferId)
        );
        destBridge.bridgeIn(transferId, recipient, 3 ether);

        assertEq(destToken.balanceOf(recipient), 3 ether);
    }

    function testBridgeInRevertsWhenNotRelayer() public {
        vm.prank(stranger);
        vm.expectRevert(CustomBridge.CustomBridge__OnlyRelayer.selector);
        destBridge.bridgeIn(keccak256("transfer-1"), recipient, 3 ether);
    }

    /*//////////////////////////////////////////////////////////////
                             FULL ROUND TRIP
    //////////////////////////////////////////////////////////////*/

    function testFullBridgeRoundTrip() public {
        uint256 amount = 4 ether;

        // 1. User burns on the source chain.
        vm.prank(user);
        bytes32 transferId = sourceBridge.bridgeOut(FUJI_CHAIN_ID, recipient, amount);

        // 2. The authorized backend relays the confirmed transfer.
        vm.prank(relayer);
        destBridge.bridgeIn(transferId, recipient, amount);

        // Supply moved, not created: -4 on source, +4 on destination.
        assertEq(sourceToken.balanceOf(user), 6 ether);
        assertEq(destToken.balanceOf(recipient), 4 ether);
        assertEq(sourceToken.totalSupply() + destToken.totalSupply(), 10 ether);
    }

    /*//////////////////////////////////////////////////////////////
                           ACCESS CONTROL
    //////////////////////////////////////////////////////////////*/

    function testOnlyOwnerCanSetRelayerAndAllowlist() public {
        vm.prank(stranger);
        vm.expectRevert();
        sourceBridge.setRelayer(stranger);

        vm.prank(stranger);
        vm.expectRevert();
        sourceBridge.allowlistDestinationChain(1, true);
    }

    function testOnlyBridgeCanMintAndBurn() public {
        vm.prank(stranger);
        vm.expectRevert(BridgeToken.BridgeToken__OnlyBridge.selector);
        sourceToken.mint(stranger, 100 ether);

        vm.prank(stranger);
        vm.expectRevert(BridgeToken.BridgeToken__OnlyBridge.selector);
        sourceToken.burn(user, 1 ether);
    }

    function testFaucetMintsDemoTokens() public {
        vm.prank(stranger);
        sourceToken.faucet();
        assertEq(sourceToken.balanceOf(stranger), 10 ether);
    }
}
