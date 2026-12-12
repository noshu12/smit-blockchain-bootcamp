// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

/*
 * @title OracleLib
 * @author Patrick Collins
 * @notice Ye library Chainlink Oracle ki price ko stale hone se check karti hai.
 * Agar price purani ho to function revert kar dega, aur DSCEngine ruk jayega, ye jaan boojh kar hai.
 * Hum chahte hain ke price purani ho to engine freeze ho jaye.
 */
library OracleLib {
    error OracleLib__StalePrice();

    uint256 private constant TIMEOUT = 3 hours;

    function staleCheckLatestRoundData(AggregatorV3Interface priceFeed)
        public
        view
        returns (uint80, int256, uint256, uint256, uint80)
    {
        // View call to a trusted feed; called from a bounded loop (2 collateral tokens), safe by design
        // forge-lint: disable-next-line(calls-loop)
        (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound) = priceFeed.latestRoundData();

        uint256 secondsSince = block.timestamp - updatedAt;
        // Stale price must fail closed; 3-hour timeout vs seconds of validator drift
        // forge-lint: disable-next-line(block-timestamp, require-revert-in-loop)
        if (secondsSince > TIMEOUT) revert OracleLib__StalePrice();

        return (roundId, answer, startedAt, updatedAt, answeredInRound);
    }
}