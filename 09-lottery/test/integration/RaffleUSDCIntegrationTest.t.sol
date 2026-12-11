// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {DeployRaffleUSDC} from "../../script/DeployRaffleUSDC.s.sol";
import {RaffleUSDC} from "../../src/RaffleUSDC.sol";
import {MockUSDC} from "../../src/MockUSDC.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract RaffleUSDCIntegrationTest is Test {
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

    function testUserCanEnterRaffleAndWinnerIsPicked() public {
        // 1. Enter - PLAYER + 4 aur players, total 5 (har ek pehle approve karta hai)
        vm.startPrank(PLAYER);
        mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
        raffleUsdc.enterRaffle();
        vm.stopPrank();

        for (uint256 i = 1; i <= 4; i++) {
            address additionalPlayer = address(uint160(100 + i));
            mockUsdc.mint(additionalPlayer, STARTING_USDC_BALANCE);
            vm.startPrank(additionalPlayer);
            mockUsdc.approve(address(raffleUsdc), usdcEntranceFee);
            raffleUsdc.enterRaffle();
            vm.stopPrank();
        }

        uint256 prize = usdcEntranceFee * 5; // 50 USDC

        // 2. Time aage - interval khatam
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        // 3. Upkeep - draw trigger
        raffleUsdc.performUpkeep("");
        uint256 requestId = raffleUsdc.getLastRequestId();
        assert(requestId != 0);

        // 4. Mock VRF - random number de kar winner nikalo
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(requestId, address(raffleUsdc));

        // 5. Checks
        address recentWinner = raffleUsdc.getRecentWinner();
        assert(recentWinner != address(0));
        assert(raffleUsdc.getRaffleState() == RaffleUSDC.RaffleState.OPEN);
        assert(raffleUsdc.getNumberOfPlayers() == 0);
        assert(raffleUsdc.getPrizePool() == 0);
        assert(mockUsdc.balanceOf(recentWinner) == STARTING_USDC_BALANCE + prize - usdcEntranceFee);
    }
}
