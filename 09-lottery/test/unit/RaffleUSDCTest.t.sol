// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {DeployRaffleUSDC} from "../../script/DeployRaffleUSDC.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {RaffleUSDC} from "../../src/RaffleUSDC.sol";
import {MockUSDC} from "../../src/MockUSDC.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract RaffleUSDCTest is Test {
    RaffleUSDC raffleUsdc;
    HelperConfig helperConfig;
    MockUSDC mockUsdc;

    uint256 usdcEntranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint256 subscriptionId;
    uint32 callbackGasLimit;
    address link;
    address usdc;

    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_USDC_BALANCE = 1000_000_000; // 1000 USDC (6 decimals)

    event EnteredRaffle(address indexed player);

    function setUp() external {
        DeployRaffleUSDC deployer = new DeployRaffleUSDC();
        (raffleUsdc, helperConfig) = deployer.run();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();
        usdcEntranceFee = config.usdcEntranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        gasLane = config.gasLane;
        subscriptionId = config.subscriptionId;
        callbackGasLimit = config.callbackGasLimit;
        link = config.link;
        usdc = config.usdc;
        mockUsdc = MockUSDC(usdc);
        mockUsdc.mint(PLAYER, STARTING_USDC_BALANCE);
    }

    function _enterAs(address player) internal {
        vm.startPrank(player);
        mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
        raffleUsdc.enterRaffle();
        vm.stopPrank();
    }

    function testRaffleInitializesInOpenState() public view {
        assert(raffleUsdc.getRaffleState() == RaffleUSDC.RaffleState.OPEN);
    }

    function testUsdcConfigIsCorrect() public view {
        assert(raffleUsdc.getUsdcToken() == usdc);
        assert(raffleUsdc.getEntranceFee() == usdcEntranceFee);
        assert(raffleUsdc.getPrizePool() == 0);
    }

    function testRevertsWhenNotApproved() public {
        vm.prank(PLAYER);
        vm.expectRevert("MockUSDC: insufficient allowance");
        raffleUsdc.enterRaffle();
    }

    function testRevertsWhenNotEnoughUsdc() public {
        address poorPlayer = makeAddr("poorPlayer");
        vm.startPrank(poorPlayer);
        mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
        vm.expectRevert("MockUSDC: insufficient balance");
        raffleUsdc.enterRaffle();
        vm.stopPrank();
    }

    function testRaffleRecordsPlayerWhenTheyEnter() public {
        _enterAs(PLAYER);
        assert(raffleUsdc.getPlayer(0) == PLAYER);
        assert(raffleUsdc.getPrizePool() == usdcEntranceFee);
    }

    function testEmitsEventOnEntrance() public {
        vm.startPrank(PLAYER);
        mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
        vm.expectEmit(true, false, false, false, address(raffleUsdc));
        emit EnteredRaffle(PLAYER);
        raffleUsdc.enterRaffle();
        vm.stopPrank();
    }

    function testCantEnterWhenRaffleIsCalculating() public {
    _enterAs(PLAYER);
    vm.warp(block.timestamp + interval + 1);
    vm.roll(block.number + 1);
    raffleUsdc.performUpkeep("");
    vm.startPrank(PLAYER);
    mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
    vm.expectRevert(RaffleUSDC.RaffleUSDC__RaffleNotOpen.selector);
    raffleUsdc.enterRaffle();
    vm.stopPrank();
}


    function testCheckUpkeepReturnsFalseIfItHasNoBalance() public {
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        (bool upkeepNeeded, ) = raffleUsdc.checkUpkeep("");
        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfRaffleIsntOpen() public {
        _enterAs(PLAYER);
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffleUsdc.performUpkeep("");
        (bool upkeepNeeded, ) = raffleUsdc.checkUpkeep("");
        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfEnoughTimeHasntPassed() public {
        _enterAs(PLAYER);
        (bool upkeepNeeded, ) = raffleUsdc.checkUpkeep("");
        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsTrueWhenParametersGood() public {
        _enterAs(PLAYER);
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        (bool upkeepNeeded, ) = raffleUsdc.checkUpkeep("");
        assert(upkeepNeeded);
    }

    function testPerformUpkeepCanOnlyRunIfCheckUpkeepIsTrue() public {
        uint256 currentBalance = 0;
        uint256 numPlayers = 0;
        uint256 raffleState = 0;
        vm.expectRevert(
            abi.encodeWithSelector(
                RaffleUSDC.RaffleUSDC__UpkeepNotNeeded.selector,
                currentBalance,
                numPlayers,
                raffleState
            )
        );
        raffleUsdc.performUpkeep("");
    }

    function testPerformUpkeepUpdatesRaffleStateAndEmitsRequestId() public {
        _enterAs(PLAYER);
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffleUsdc.performUpkeep("");
        assert(raffleUsdc.getRaffleState() == RaffleUSDC.RaffleState.CALCULATING);
        assert(raffleUsdc.getLastRequestId() != 0);
    }

    function testFulfillRandomWordsCanOnlyBeCalledAfterPerformUpkeep() public {
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(0, address(raffleUsdc));
    }

    function testFulfillRandomWordsPicksAWinnerResetsAndSendsMoney() public {
        _enterAs(PLAYER);
        uint256 additionalEntrants = 4;
        for (uint256 i = 1; i <= additionalEntrants; i++) {
            address player = address(uint160(100 + i));
            mockUsdc.mint(player, STARTING_USDC_BALANCE);
            _enterAs(player);
        }
        uint256 prize = usdcEntranceFee * 5;
        uint256 previousTimeStamp = raffleUsdc.getLastTimeStamp();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffleUsdc.performUpkeep("");
        uint256 requestId = raffleUsdc.getLastRequestId();
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(requestId, address(raffleUsdc));
        address winner = raffleUsdc.getRecentWinner();
        assert(raffleUsdc.getRaffleState() == RaffleUSDC.RaffleState.OPEN);
        assert(winner != address(0));
        assert(raffleUsdc.getNumberOfPlayers() == 0);
        assert(raffleUsdc.getLastTimeStamp() > previousTimeStamp);
        assert(raffleUsdc.getPrizePool() == 0);
        assert(mockUsdc.balanceOf(winner) == STARTING_USDC_BALANCE + prize - usdcEntranceFee);
    }
}
