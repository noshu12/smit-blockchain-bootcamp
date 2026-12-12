// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {StablecoinEngineV1} from "../src/StablecoinEngineV1.sol";
import {StablecoinEngineV2} from "../src/StablecoinEngineV2.sol";

/*
 * UpgradeToV2 — Assignment 19, STEP 2: V1 -> V2 upgrade.
 *
 * Kya hota hai:
 * 1. StablecoinEngineV2 implementation deploy hoti hai
 * 2. Proxy par upgradeToAndCall() chalta hai (sirf owner kar sakta hai)
 * 3. Proxy address WAHI rehta hai — sirf peeche ka logic badalta hai
 * 4. Collateral aur debt waise ke waise rehte hain (storage layout same hai)
 * 5. Us ke baad har mint par $1 fee treasury ko jayegi
 *
 * Chahiye: .env mein PROXY_ADDRESS (V1 deploy ke baad wala proxy address).
 */
contract UpgradeToV2 is Script {
    function run() external returns (StablecoinEngineV2) {
        address proxyAddress = vm.envAddress("PROXY_ADDRESS");
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerKey);
        StablecoinEngineV2 engineV2 = new StablecoinEngineV2();
        StablecoinEngineV1(proxyAddress).upgradeToAndCall(address(engineV2), "");
        vm.stopBroadcast();

        return engineV2;
    }
}
