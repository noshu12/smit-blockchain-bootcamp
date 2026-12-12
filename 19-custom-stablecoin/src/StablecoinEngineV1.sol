// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CustomStablecoin} from "./CustomStablecoin.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {OracleLib} from "./libraries/OracleLib.sol";

/*
 * @title StablecoinEngineV1
 * @author Noushad Alam
 * @notice Assignment 19 — UUPS upgradeable stablecoin engine, VERSION 1.
 * V1 mein minting BILKUL FREE hai — koi fee nahi. Fee V2 mein aayegi.
 *
 * Ye 18-stablecoin wale DSCEngine jaisa hai, lekin UUPS upgradeable hai:
 * - Constructor ki jagah initialize() chalti hai (proxy deploy hote waqt).
 * - Storage variables ka order V2 mein EXACTLY yahi rehna chahiye,
 *   warna upgrade ke baad collateral aur debt ka data kharab ho jayega.
 * - s_treasury V1 mein set hoti hai lekin use nahi hoti — V2 is ko fee ke liye use karega.
 *   Is liye treasury ka slot V1 mein hi reserve hai.
 *
 * Rules: 1 CSC = $1, 200% overcollateralized, health factor >= 1,
 * liquidation threshold 50%, liquidation bonus 10%.
 */
contract StablecoinEngineV1 is Initializable, OwnableUpgradeable, UUPSUpgradeable, ReentrancyGuard {
    ///////////////
    // Errors
    ///////////////
    error StablecoinEngineV1__NeedsMoreThanZero();
    error StablecoinEngineV1__TokenAddressesAndPriceFeedAddressesMustBeSameLength();
    error StablecoinEngineV1__NotAllowedToken();
    error StablecoinEngineV1__TransferFailed();
    error StablecoinEngineV1__BreaksHealthFactor(uint256 healthFactor);
    error StablecoinEngineV1__MintFailed();
    error StablecoinEngineV1__HealthFactorOk();
    error StablecoinEngineV1__HealthFactorNotImproved();
    error StablecoinEngineV1__NotZeroAddress();

    ///////////////////////
    // State Variables
    ///////////////////////
    // !! STORAGE LAYOUT — V2 mein ye variables isi order mein hone chahiye !!
    using OracleLib for AggregatorV3Interface;

    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant LIQUIDATION_THRESHOLD = 50; // 200% overcollateralized
    uint256 private constant LIQUIDATION_PRECISION = 100;
    uint256 private constant MIN_HEALTH_FACTOR = 1e18;
    uint256 private constant LIQUIDATION_BONUS = 10; // 10% bonus

    mapping(address token => address priceFeed) private s_priceFeeds;
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited;
    mapping(address user => uint256 amountCscMinted) private s_cscMinted;
    address[] private s_collateralTokens;

    CustomStablecoin private s_csc;
    address private s_treasury;

    ///////////////////////
    // Events
    ///////////////////////
    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);
    event CollateralRedeemed(
        address indexed redeemedFrom, address indexed redeemedTo, address indexed token, uint256 amount
    );

    ///////////////////////
    // Modifiers
    ///////////////////////
    modifier moreThanZero(uint256 amount) {
        if (amount == 0) {
            revert StablecoinEngineV1__NeedsMoreThanZero();
        }
        _;
    }

    modifier isAllowedToken(address token) {
        if (s_priceFeeds[token] == address(0)) {
            revert StablecoinEngineV1__NotAllowedToken();
        }
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    ///////////////////////
    // Initializer (constructor ki jagah)
    ///////////////////////
    function initialize(
        address[] memory tokenAddresses,
        address[] memory priceFeedAddresses,
        address cscAddress,
        address treasuryAddress
    ) public initializer {
        __Ownable_init(msg.sender);
        // OZ v5 mein ReentrancyGuardUpgradeable nahi hota — ye ReentrancyGuard
        // namespaced (ERC-7201) slot use karta hai, is liye proxy storage se
        // takraata nahi aur upgradeable contract mein seedha inherit ho sakta hai.
        // Is ka koi init function nahi hota.
        if (cscAddress == address(0) || treasuryAddress == address(0)) {
            revert StablecoinEngineV1__NotZeroAddress();
        }
        if (tokenAddresses.length != priceFeedAddresses.length) {
            revert StablecoinEngineV1__TokenAddressesAndPriceFeedAddressesMustBeSameLength();
        }
        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddresses[i];
            s_collateralTokens.push(tokenAddresses[i]);
        }
        s_csc = CustomStablecoin(cscAddress);
        s_treasury = treasuryAddress;
    }

    ///////////////////////
    // External Functions
    ///////////////////////
    function depositCollateralAndMintCsc(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountCscToMint
    ) external {
        depositCollateral(tokenCollateralAddress, amountCollateral);
        mintCsc(amountCscToMint);
    }

    function depositCollateral(address tokenCollateralAddress, uint256 amountCollateral)
        public
        nonReentrant
        moreThanZero(amountCollateral)
        isAllowedToken(tokenCollateralAddress)
    {
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited(msg.sender, tokenCollateralAddress, amountCollateral);
        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert StablecoinEngineV1__TransferFailed();
        }
    }

    function redeemCollateralForCsc(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountCscToBurn
    ) external {
        burnCsc(amountCscToBurn);
        redeemCollateral(tokenCollateralAddress, amountCollateral);
    }

    function redeemCollateral(address tokenCollateralAddress, uint256 amountCollateral)
        public
        nonReentrant
        moreThanZero(amountCollateral)
    {
        _redeemCollateral(msg.sender, msg.sender, tokenCollateralAddress, amountCollateral);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    // V1: minting FREE hai — poora amount user ko milta hai, treasury ko kuch nahi.
    function mintCsc(uint256 amountCscToMint) public nonReentrant moreThanZero(amountCscToMint) {
        s_cscMinted[msg.sender] += amountCscToMint;
        _revertIfHealthFactorIsBroken(msg.sender);
        bool minted = s_csc.mint(msg.sender, amountCscToMint);
        if (!minted) {
            revert StablecoinEngineV1__MintFailed();
        }
    }

    function burnCsc(uint256 amount) public moreThanZero(amount) {
        _burnCsc(amount, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    function liquidate(address collateral, address user, uint256 debtToCover)
        external
        nonReentrant
        moreThanZero(debtToCover)
    {
        uint256 startingUserHealthFactor = _healthFactor(user);
        if (startingUserHealthFactor >= MIN_HEALTH_FACTOR) {
            revert StablecoinEngineV1__HealthFactorOk();
        }
        uint256 tokenAmountFromDebtCovered = getTokenAmountFromUsd(collateral, debtToCover);
        uint256 bonusCollateral = (tokenAmountFromDebtCovered * LIQUIDATION_BONUS) / LIQUIDATION_PRECISION;
        uint256 totalCollateralToRedeem = tokenAmountFromDebtCovered + bonusCollateral;
        _redeemCollateral(user, msg.sender, collateral, totalCollateralToRedeem);
        _burnCsc(debtToCover, user, msg.sender);
        uint256 endingUserHealthFactor = _healthFactor(user);
        if (endingUserHealthFactor <= startingUserHealthFactor) {
            revert StablecoinEngineV1__HealthFactorNotImproved();
        }
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    function getHealthFactor(address user) external view returns (uint256) {
        return _healthFactor(user);
    }

    ///////////////////////
    // Private & Internal View Functions
    ///////////////////////
    function _burnCsc(uint256 amountCscToBurn, address onBehalfOf, address cscFrom) private {
        s_cscMinted[onBehalfOf] -= amountCscToBurn;
        bool success = s_csc.transferFrom(cscFrom, address(this), amountCscToBurn);
        if (!success) {
            revert StablecoinEngineV1__TransferFailed();
        }
        s_csc.burn(amountCscToBurn);
    }

    function _redeemCollateral(address from, address to, address tokenCollateralAddress, uint256 amountCollateral)
        private
    {
        s_collateralDeposited[from][tokenCollateralAddress] -= amountCollateral;
        // Event emitted before the external call (checks-effects-interactions), safe by design
        // forge-lint: disable-next-line(reentrancy-events)
        emit CollateralRedeemed(from, to, tokenCollateralAddress, amountCollateral);
        // Private function, only called from nonReentrant entry points; state already updated
        // forge-lint: disable-next-line(reentrancy-no-eth)
        bool success = IERC20(tokenCollateralAddress).transfer(to, amountCollateral);
        if (!success) {
            revert StablecoinEngineV1__TransferFailed();
        }
    }

    function _getAccountInformation(address user)
        private
        view
        returns (uint256 totalCscMinted, uint256 collateralValueInUsd)
    {
        totalCscMinted = s_cscMinted[user];
        collateralValueInUsd = getAccountCollateralValue(user);
    }

    function _healthFactor(address user) private view returns (uint256) {
        (uint256 totalCscMinted, uint256 collateralValueInUsd) = _getAccountInformation(user);
        if (totalCscMinted == 0) return type(uint256).max;
        uint256 collateralAdjustedForThreshold = (collateralValueInUsd * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
        // Multiplication happens before division; PRECISION keeps 18 decimals
        // forge-lint: disable-next-line(divide-before-multiply)
        return (collateralAdjustedForThreshold * PRECISION) / totalCscMinted;
    }

    function _revertIfHealthFactorIsBroken(address user) internal view {
        uint256 userHealthFactor = _healthFactor(user);
        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert StablecoinEngineV1__BreaksHealthFactor(userHealthFactor);
        }
    }

    ///////////////////////
    // Public & External View Functions
    ///////////////////////
    function getTokenAmountFromUsd(address token, uint256 usdAmountInWei) public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        // Only price is needed; staleness is already checked inside staleCheckLatestRoundData
        // forge-lint: disable-next-line(unused-return)
        (, int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        // Chainlink prices are positive; stale data reverts inside the library
        // forge-lint: disable-next-line(unsafe-typecast)
        return (usdAmountInWei * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION);
    }

    function getAccountCollateralValue(address user) public view returns (uint256 totalCollateralValueInUsd) {
        for (uint256 i = 0; i < s_collateralTokens.length; i++) {
            address token = s_collateralTokens[i];
            uint256 amount = s_collateralDeposited[user][token];
            totalCollateralValueInUsd += getUsdValue(token, amount);
        }
        return totalCollateralValueInUsd;
    }

    function getUsdValue(address token, uint256 amount) public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        // Only price is needed; staleness checked inside the library; loop is bounded (1 token)
        // forge-lint: disable-next-line(unused-return, calls-loop)
        (, int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        // Chainlink prices are positive; stale data reverts inside the library
        // forge-lint: disable-next-line(unsafe-typecast)
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }

    function getCollateralTokens() external view returns (address[] memory) {
        return s_collateralTokens;
    }

    function getCollateralBalanceOfUser(address user, address token) external view returns (uint256) {
        return s_collateralDeposited[user][token];
    }

    function getAccountInformation(address user)
        external
        view
        returns (uint256 totalCscMinted, uint256 collateralValueInUsd)
    {
        (totalCscMinted, collateralValueInUsd) = _getAccountInformation(user);
    }

    function getPrecision() external pure returns (uint256) {
        return PRECISION;
    }

    function getAdditionalFeedPrecision() external pure returns (uint256) {
        return ADDITIONAL_FEED_PRECISION;
    }

    function getLiquidationThreshold() external pure returns (uint256) {
        return LIQUIDATION_THRESHOLD;
    }

    function getLiquidationBonus() external pure returns (uint256) {
        return LIQUIDATION_BONUS;
    }

    function getLiquidationPrecision() external pure returns (uint256) {
        return LIQUIDATION_PRECISION;
    }

    function getMinHealthFactor() external pure returns (uint256) {
        return MIN_HEALTH_FACTOR;
    }

    function getCollateralTokenPriceFeed(address token) external view returns (address) {
        return s_priceFeeds[token];
    }

    function getCsc() external view returns (address) {
        return address(s_csc);
    }

    function getTreasury() external view returns (address) {
        return s_treasury;
    }

    // Upgrade ki ijazat: sirf owner
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
