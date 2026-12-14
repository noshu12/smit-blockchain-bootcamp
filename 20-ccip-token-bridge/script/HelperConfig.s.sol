// SPDX-License-Identifier: MIT
pragma solidity 0.8.38;

import {Script} from "forge-std/Script.sol";
import {MockCCIPRouter} from "../src/mocks/MockCCIPRouter.sol";
import {ERC20Mock} from "../src/mocks/ERC20Mock.sol";

/// @title HelperConfig
/// @notice CCIP addresses for each network this assignment runs on.
/// @dev Router, LINK and CCIP-BnM addresses are from the official CCIP
///      Directory: https://docs.chain.link/ccip/directory/testnet
contract HelperConfig is Script {
    struct NetworkConfig {
        address router;
        address link;
        address ccipBnM;
        uint64 chainSelector;
        uint256 deployerKey;
    }

    uint64 public constant SEPOLIA_SELECTOR = 16015286601757825753;
    uint64 public constant FUJI_SELECTOR = 14767482510784806043;
    uint256 public constant DEFAULT_ANVIL_KEY =
        0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    NetworkConfig private s_activeNetworkConfig;

    constructor() {
        if (block.chainid == 11155111) {
            s_activeNetworkConfig = getSepoliaConfig();
        } else if (block.chainid == 43113) {
            s_activeNetworkConfig = getFujiConfig();
        } else {
            s_activeNetworkConfig = getOrCreateAnvilConfig();
        }
    }

    function getActiveNetworkConfig() external view returns (NetworkConfig memory) {
        return s_activeNetworkConfig;
    }

    /// @notice Ethereum Sepolia: the SOURCE chain in this assignment.
    function getSepoliaConfig() public view returns (NetworkConfig memory) {
        return NetworkConfig({
            router: 0x0BF3dE8c5D3e8A2B34D2BEeB17ABfCeBaf363A59,
            link: 0x779877A7B0D9E8603169DdbD7836e478b4624789,
            ccipBnM: 0xFd57b4ddBf88a4e07fF4e34C487b99af2Fe82a05,
            chainSelector: SEPOLIA_SELECTOR,
            deployerKey: vm.envUint("PRIVATE_KEY")
        });
    }

    /// @notice Avalanche Fuji: the DESTINATION chain in this assignment.
    function getFujiConfig() public view returns (NetworkConfig memory) {
        return NetworkConfig({
            router: 0xF694E193200268f9a4868e4Aa017A0118C9a8177,
            link: 0x0b9d5D9136855f6FEc3c0993feE6E9CE8a297846,
            ccipBnM: 0xD21341536c5cF5EB1bcb58f6723cE26e8D8E90e4,
            chainSelector: FUJI_SELECTOR,
            deployerKey: vm.envUint("PRIVATE_KEY")
        });
    }

    /// @notice Local Anvil: deploy mocks so scripts also run locally.
    function getOrCreateAnvilConfig() public returns (NetworkConfig memory) {
        if (s_activeNetworkConfig.router != address(0)) {
            return s_activeNetworkConfig;
        }

        vm.startBroadcast(DEFAULT_ANVIL_KEY);
        MockCCIPRouter mockRouter = new MockCCIPRouter();
        ERC20Mock mockLink = new ERC20Mock("Chainlink Token", "LINK");
        ERC20Mock mockBnM = new ERC20Mock("CCIP-BnM", "CCIP-BnM");
        vm.stopBroadcast();

        return NetworkConfig({
            router: address(mockRouter),
            link: address(mockLink),
            ccipBnM: address(mockBnM),
            chainSelector: SEPOLIA_SELECTOR,
            deployerKey: DEFAULT_ANVIL_KEY
        });
    }
}
