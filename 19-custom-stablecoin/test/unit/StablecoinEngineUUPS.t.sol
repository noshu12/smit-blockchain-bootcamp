// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {CustomStablecoin} from "../../src/CustomStablecoin.sol";
import {StablecoinEngineV1} from "../../src/StablecoinEngineV1.sol";
import {StablecoinEngineV2} from "../../src/StablecoinEngineV2.sol";
import {MockV3Aggregator} from "../mocks/MockV3Aggregator.sol";
import {ERC20Mock} from "../mocks/ERC20Mock.sol";

/*
 * Assignment 19 — Custom stablecoin, $1 mint fee + UUPS V1 -> V2.
 *
 * Kahani: V1 deploy hoti hai fee-free. User (borrower) 10 WETH jama kar ke
 * 100 CSC mint karta hai — treasury ko kuch nahi milta.
 * Phir engine V2 mein upgrade hoti hai. Proxy address, collateral aur debt
 * sab waise ke waise rehte hain. Ab agla mint: user ko (amount - $1) milta hai
 * aur $1 (1 CSC) treasury ko jata hai.
 *
 * Price: mock feed ETH = $2000. 10 WETH = $20,000 collateral.
 * 100 CSC debt par health factor = (20000 * 50%) / 100 = 100.
 */
contract StablecoinEngineUUPSTest is Test {
    CustomStablecoin public csc;
    StablecoinEngineV1 public engineV1;
    StablecoinEngineV2 public engineV2;
    ERC1967Proxy public proxy;
    MockV3Aggregator public ethUsdPriceFeed;
    ERC20Mock public weth;

    address public USER = makeAddr("user");
    address public TREASURY = makeAddr("treasury");

    uint256 public constant DEPOSIT_AMOUNT = 10 ether; // 10 WETH = $20,000
    uint256 public constant FIRST_MINT = 100 ether; // 100 CSC (V1, fee-free)

    event MintFeePaid(address indexed user, address indexed treasury, uint256 fee);

    function setUp() public {
        ethUsdPriceFeed = new MockV3Aggregator(8, 2000e8);
        weth = new ERC20Mock();
        weth.mint(USER, 100 ether);

        csc = new CustomStablecoin();
        engineV1 = new StablecoinEngineV1();

        address[] memory tokens = new address[](1);
        tokens[0] = address(weth);
        address[] memory feeds = new address[](1);
        feeds[0] = address(ethUsdPriceFeed);

        // Proxy deploy: V1 implementation + initialize() ek saath
        proxy = new ERC1967Proxy(
            address(engineV1),
            abi.encodeCall(StablecoinEngineV1.initialize, (tokens, feeds, address(csc), TREASURY))
        );

        // Token ka owner proxy hai — V1 ho ya V2, owner hamesha proxy hi rehta hai
        csc.transferOwnership(address(proxy));

        // User ne proxy ko WETH kharch karne ki ijazat di
        vm.prank(USER);
        weth.approve(address(proxy), type(uint256).max);
    }

    // V1 mein minting FREE hai — poora 100 CSC user ko, treasury ko 0
    function testV1MintIsFeeFree() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);

        assertEq(csc.balanceOf(USER), FIRST_MINT);
        assertEq(csc.balanceOf(TREASURY), 0);
    }

    // Borrower position khuli: collateral aur debt record hue, health factor > 1
    function testBorrowerPositionOpened() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);

        assertEq(StablecoinEngineV1(address(proxy)).getCollateralBalanceOfUser(USER, address(weth)), DEPOSIT_AMOUNT);
        (uint256 debt, uint256 collateralValue) =
            StablecoinEngineV1(address(proxy)).getAccountInformation(USER);
        assertEq(debt, FIRST_MINT);
        assertEq(collateralValue, 20000 ether); // 10 WETH * $2000
        assertGt(StablecoinEngineV1(address(proxy)).getHealthFactor(USER), 1 ether);
    }

    // Upgrade ke baad: proxy address, collateral aur debt — teeno waise ke waise
    function testUpgradePreservesProxyAddressCollateralAndDebt() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);

        address proxyBefore = address(proxy);
        uint256 collateralBefore =
            StablecoinEngineV1(address(proxy)).getCollateralBalanceOfUser(USER, address(weth));
        (uint256 debtBefore,) = StablecoinEngineV1(address(proxy)).getAccountInformation(USER);
        address cscBefore = StablecoinEngineV1(address(proxy)).getCsc();

        _upgradeToV2();

        assertEq(address(proxy), proxyBefore);
        assertEq(StablecoinEngineV2(address(proxy)).getCollateralBalanceOfUser(USER, address(weth)), collateralBefore);
        (uint256 debtAfter,) = StablecoinEngineV2(address(proxy)).getAccountInformation(USER);
        assertEq(debtAfter, debtBefore);
        assertEq(StablecoinEngineV2(address(proxy)).getCsc(), cscBefore);
        assertEq(StablecoinEngineV2(address(proxy)).getTreasury(), TREASURY);
    }

    // V2 mein agla mint: user ko 49 CSC, treasury ko $1 (1 CSC), debt +50
    function testV2MintSendsOneDollarFeeToTreasury() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);
        _upgradeToV2();

        uint256 secondMint = 50 ether;
        vm.expectEmit(true, true, false, true, address(proxy));
        emit MintFeePaid(USER, TREASURY, 1 ether);

        vm.prank(USER);
        StablecoinEngineV2(address(proxy)).mintCsc(secondMint);

        assertEq(csc.balanceOf(USER), FIRST_MINT + secondMint - 1 ether); // 100 + 49
        assertEq(csc.balanceOf(TREASURY), 1 ether); // flat $1 fee
        (uint256 debt,) = StablecoinEngineV2(address(proxy)).getAccountInformation(USER);
        assertEq(debt, FIRST_MINT + secondMint); // debt poora amount hai
    }

    // Fee se baraabar ya chhota mint nahi ho sakta (user ko kuch bachega hi nahi)
    function testV2MintAtOrBelowFeeReverts() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);
        _upgradeToV2();

        vm.prank(USER);
        vm.expectRevert(StablecoinEngineV2.StablecoinEngineV2__MintAmountTooSmall.selector);
        StablecoinEngineV2(address(proxy)).mintCsc(1 ether);

        vm.prank(USER);
        vm.expectRevert(StablecoinEngineV2.StablecoinEngineV2__MintAmountTooSmall.selector);
        StablecoinEngineV2(address(proxy)).mintCsc(0.5 ether);
    }

    // Owner ke ilawa koi upgrade nahi kar sakta
    function testNonOwnerCannotUpgrade() public {
        engineV2 = new StablecoinEngineV2();
        address stranger = makeAddr("stranger");
        vm.prank(stranger);
        vm.expectRevert();
        StablecoinEngineV1(address(proxy)).upgradeToAndCall(address(engineV2), "");
    }

    // Upgrade ke baad bhi health factor ka rule lagta hai — zyada mint revert
    function testHealthFactorEnforcedAfterUpgrade() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);
        _upgradeToV2();

        vm.prank(USER);
        vm.expectRevert();
        StablecoinEngineV2(address(proxy)).mintCsc(20000 ether);
    }

    // Upgrade ke baad burn aur redeem abhi bhi kaam karte hain
    function testBurnAndRedeemStillWorksAfterUpgrade() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);
        _upgradeToV2();

        vm.prank(USER);
        csc.approve(address(proxy), 50 ether);
        vm.prank(USER);
        StablecoinEngineV2(address(proxy)).burnCsc(50 ether);

        vm.prank(USER);
        StablecoinEngineV2(address(proxy)).redeemCollateral(address(weth), 1 ether);

        assertEq(StablecoinEngineV2(address(proxy)).getCollateralBalanceOfUser(USER, address(weth)), 9 ether);
        (uint256 debt,) = StablecoinEngineV2(address(proxy)).getAccountInformation(USER);
        assertEq(debt, 50 ether);
        assertEq(weth.balanceOf(USER), 100 ether - DEPOSIT_AMOUNT + 1 ether);
    }

    // Fee exactly $1 hai, aur har mint par dobara $1 jata hai (accumulate hota hai)
    function testV2FeeIsExactlyOneDollarAndAccumulates() public {
        vm.prank(USER);
        StablecoinEngineV1(address(proxy)).depositCollateralAndMintCsc(address(weth), DEPOSIT_AMOUNT, FIRST_MINT);
        _upgradeToV2();

        assertEq(StablecoinEngineV2(address(proxy)).getMintFee(), 1 ether);

        vm.prank(USER);
        StablecoinEngineV2(address(proxy)).mintCsc(10 ether);
        vm.prank(USER);
        StablecoinEngineV2(address(proxy)).mintCsc(10 ether);

        assertEq(csc.balanceOf(TREASURY), 2 ether); // 2 mints = $2 fee
        assertEq(csc.balanceOf(USER), FIRST_MINT + 18 ether); // 100 + 9 + 9
    }

    // Helper: V2 deploy kar ke proxy ko upgrade karo (sirf owner = ye test contract)
    function _upgradeToV2() internal {
        engineV2 = new StablecoinEngineV2();
        StablecoinEngineV1(address(proxy)).upgradeToAndCall(address(engineV2), "");
    }
}
