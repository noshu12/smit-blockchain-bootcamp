// SPDX-License-Identifier: MIT
pragma solidity ^0.8.38;

import "forge-std/Script.sol";
import "../src/WETH.sol";

/// @notice Anvil par WETH deploy karne ka script.
/// @dev Anvil chal raha ho to: forge script script/DeployWETH.s.sol --rpc-url http://localhost:8545 --broadcast
contract DeployWETH is Script {
    function run() external returns (WETH weth) {
        vm.startBroadcast();
        weth = new WETH();
        vm.stopBroadcast();
        console.log("WETH deployed at:", address(weth));
    }
}
