# Decentralized Lottery — Raffle (ETH + USDC)

Assignment 9: build a lottery that accepts entry fees in test USDC. Use Chainlink Automation to start the draw when the entry period ends and Chainlink VRF to select a winner. Check the payout and open the next round.

> Note: this code now uses Chainlink VRF v2.5 (`VRFConsumerBaseV2Plus`) and manual `performUpkeep`. Chainlink Automation registration is deprecated, so the draw is started by calling `performUpkeep` by hand instead of by Automation. The old VRF v2 code was migrated to v2.5 on 2026-12-11 because VRF v2 is dead.

## How the lottery works

The lottery runs in a loop with two states: **OPEN** and **CALCULATING**.

1. **Enter** — while the raffle is OPEN, anyone can enter by paying the entrance fee. `enterRaffle()` records the player and emits `EnteredRaffle`.
2. **Wait** — the draw only starts when four things are true: enough time has passed since the last draw (`interval`), the raffle is OPEN, the contract holds a balance, and there is at least one player. `checkUpkeep()` checks these four conditions.
3. **Draw** — `performUpkeep()` (called by hand) switches the state to CALCULATING and asks Chainlink VRF for a random number. While CALCULATING, no one can enter.
4. **Winner** — `fulfillRandomWords()` receives the random number from VRF, picks a winner (`randomNumber % players.length`), sends the whole balance to the winner, emits `WinnerPicked`, and resets the raffle to OPEN for the next round.

## Contracts

| Contract | What it does |
|----------|--------------|
| **src/Raffle.sol** | The ETH lottery. Entrance fee is paid in ETH (`enterRaffle` is `payable`). |
| **src/RaffleUSDC.sol** | The USDC lottery. Entrance fee is 10 USDC (`10000000` base units, 6 decimals). It is **not** payable — the player must `approve` the raffle first, then `enterRaffle` pulls the USDC with `transferFrom`. |
| **src/MockUSDC.sol** | A mock USDC token for tests, so the USDC lottery can be tested without real USDC. |

Both lotteries use Chainlink **VRF v2.5** (`VRFConsumerBaseV2Plus`) for the random winner. The key VRF settings are the coordinator address, the gas lane (key hash), the subscription ID (`uint256`) and the `callbackGasLimit`. The request uses the v2.5 struct format (`VRFV2PlusClient.RandomWordsRequest`) with `extraArgs` set to LINK payment (`nativePayment: false`).

## Scripts

| Script | What it does |
|--------|--------------|
| **script/HelperConfig.s.sol** | Picks the right config per chain: a mock VRF coordinator on Anvil, the real Sepolia VRF coordinator on Sepolia. |
| **script/DeployRaffle.s.sol** | Deploys the ETH raffle. |
| **script/DeployRaffleUSDC.s.sol** | Deploys the USDC raffle. |
| **script/Interactions.s.sol** | Helper interactions (create/fund a VRF subscription, add a consumer). |

## Tests

```bash
forge test -vv
```

Unit tests (`test/unit/`) and integration tests (`test/integration/`) cover the full draw:

- The raffle starts in OPEN state.
- Entering without enough fee (or, for USDC, without approval / without enough USDC) reverts.
- Entering records the player and emits `EnteredRaffle`.
- No one can enter while the raffle is CALCULATING.
- `checkUpkeep` is false when there is no balance, the raffle is not open, or not enough time has passed — and true when all four conditions hold.
- `performUpkeep` only runs when `checkUpkeep` is true, and it switches the state to CALCULATING.
- `fulfillRandomWords` can only be called after `performUpkeep`. It picks a winner, resets the raffle, and sends the whole balance to the winner.
- The integration tests run a full draw end to end: a user enters and a winner is picked.

## Sepolia deployments

- ETH raffle (live draw completed 2026-11-20): `0x4E7c6135225061E0B2199D374c9476Af77826976`
- RaffleUSDC (current, OPEN, 0 players, 10 USDC entrance): `0xa84A419C113dA396A4aDf0dB3d030e0960aC4F07`
- Older ETH raffle stuck in CALCULATING: `0x3D17Cf3F0bC67C39A975F21EA955e47821dA6B38` — leave it as it is.
- An older USDC raffle is also stuck in CALCULATING with 40 USDC locked inside. It cannot be recovered.

## Known issues

- **VRF v2.5 subscription needed.** The code is migrated to v2.5, but a **new v2.5 subscription** must be created on Sepolia (the old v2 subscription 12606 does not work with v2.5). Create it at [vrf.chain.link](https://vrf.chain.link), fund it with LINK, put its ID in `HelperConfig.s.sol` (`subscriptionId`), then redeploy both raffles and add them as consumers. Until then, the Sepolia addresses below are the old v2 contracts.
- **The 4-player USDC draw failed** because `callbackGasLimit` 100,000 was too low (the draw needs about 153,906). That contract is stuck in CALCULATING with 40 USDC locked. The v2.5 config now uses `callbackGasLimit` 300,000 so this does not happen again.
- **Automation is deprecated.** The assignment text asks for Chainlink Automation, but registration is deprecated, so the draw is started with manual `performUpkeep`.
- The old VRF v2 subscription (12606) held about 47.25 LINK. It can be reclaimed by the owner cancelling it.
