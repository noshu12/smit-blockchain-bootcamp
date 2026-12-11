// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {Raffle} from "../../src/Raffle.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract RaffleTestIntegration is Test {
    Raffle raffle;
    HelperConfig helperConfig;

    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint256 subscriptionId;
    uint32 callbackGasLimit;
    address link;

    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_USER_BALANCE = 10 ether;

    function setUp() external {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.run();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();
        entranceFee = config.entranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        gasLane = config.gasLane;
        subscriptionId = config.subscriptionId;
        callbackGasLimit = config.callbackGasLimit;
        link = config.link;

        vm.deal(PLAYER, STARTING_USER_BALANCE);
    }

    function testUserCanEnterRaffleAndWinnerIsPicked() public {
        // 1. Enter - PLAYER + 4 aur players, total 5
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();

        for (uint256 i = 1; i <= 4; i++) {
            address additionalPlayer = address(uint160(100 + i));
            hoax(additionalPlayer, STARTING_USER_BALANCE);
            raffle.enterRaffle{value: entranceFee}();
        }

        uint256 prize = entranceFee * 5;

        // 2. Time aage - interval khatam
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        // 3. Upkeep - draw trigger
        raffle.performUpkeep("");
        uint256 requestId = raffle.getLastRequestId();
        assert(requestId != 0);

        // 4. Mock VRF - random number de kar winner nikalo
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(requestId, address(raffle));

        // 5. Checks
        address recentWinner = raffle.getRecentWinner();
        assert(recentWinner != address(0));
        assert(raffle.getRaffleState() == Raffle.RaffleState.OPEN);
        assert(raffle.getNumberOfPlayers() == 0);
        assert(address(raffle).balance == 0);
        assert(recentWinner.balance == STARTING_USER_BALANCE + prize - entranceFee);
    }
}
