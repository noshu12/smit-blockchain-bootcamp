// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {CustomStablecoin} from "../src/CustomStablecoin.sol";
import {StablecoinEngineV1} from "../src/StablecoinEngineV1.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

/*
 * DeployStablecoinEngine — Assignment 19, STEP 1: V1 deploy.
 *
 * Kya deploy hota hai:
 * 1. CustomStablecoin (CSC) token
 * 2. StablecoinEngineV1 implementation
 * 3. ERC1967Proxy — V1 ke peeche, initialize() ke saath
 * 4. CSC ki ownership proxy ko transfer (engine hi mint/burn kar sake)
 *
 * Treasury: deployer ka address (msg.sender). Sepolia par ye A1 hoga.
 * V1 mein minting FREE hai — treasury ko abhi kuch nahi milega.
 * Fee V2 mein aayegi (UpgradeToV2.s.sol).
 */
contract DeployStablecoinEngine is Script {
    function run() external returns (CustomStablecoin, StablecoinEngineV1, ERC1967Proxy, HelperConfig) {
        HelperConfig config = new HelperConfig();
        (address wethUsdPriceFeed, address weth, uint256 deployerKey) = config.activeNetworkConfig();

        address[] memory tokenAddresses = new address[](1);
        tokenAddresses[0] = weth;
        address[] memory priceFeedAddresses = new address[](1);
        priceFeedAddresses[0] = wethUsdPriceFeed;

        address treasury = msg.sender;

        vm.startBroadcast(deployerKey);
        CustomStablecoin csc = new CustomStablecoin();
        StablecoinEngineV1 engineV1 = new StablecoinEngineV1();
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(engineV1),
            abi.encodeCall(
                StablecoinEngineV1.initialize, (tokenAddresses, priceFeedAddresses, address(csc), treasury)
            )
        );
        csc.transferOwnership(address(proxy));
        vm.stopBroadcast();

        return (csc, engineV1, proxy, config);
    }
}
