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

## Sepolia deployments (VRF v2.5)

The lottery was migrated to VRF v2.5 and redeployed on Sepolia on 2026-12-12:

- ETH raffle (v2.5): `0x51835c85236de93d389574E495B7bf1443b51Ba2` (deploy tx `0xa50fd67ba0cc2900c293d4e6f7f7cac5b008942e5070dba538c4c658802e6698`, block 12317591)
- RaffleUSDC (v2.5, 10 USDC entrance): `0xd6436B18f74A506d11F31139C511A38e48067328` (deploy tx `0x44334950592f69268d21f1e3c6d802fc7cdfdf720648f886d525ca138877ebea`, block 12317592)
- VRF v2.5 subscription: `69302885100753804966886006595739262673777226965305508980688619780963339770438` (created 2026-12-12, tx `0x7d2ca8bc1546f18a17c1511d7ced4bd41678e0564a6372a2c75ca47991d1fb07`). Both raffles must be added as consumers on this subscription before a draw can run.
- Old v2 contracts (superseded, do not use): ETH raffle `0x4E7c6135225061E0B2199D374c9476Af77826976` (live draw completed 2026-11-20), RaffleUSDC `0xa84A419C113dA396A4aDf0dB3d030e0960aC4F07`.
- Older ETH raffle stuck in CALCULATING: `0x3D17Cf3F0bC67C39A975F21EA955e47821dA6B38` — leave it as it is.
- An older USDC raffle is also stuck in CALCULATING with 40 USDC locked inside. It cannot be recovered.

## Known issues

- **Both new v2.5 raffles must be added as consumers** on the v2.5 subscription (`69302885...70438`) at [vrf.chain.link](https://vrf.chain.link) before a draw can run. The subscription must also hold LINK to pay for fulfillments.
- **The 4-player USDC draw failed** because `callbackGasLimit` 100,000 was too low (the draw needs about 153,906). That contract is stuck in CALCULATING with 40 USDC locked. The v2.5 config now uses `callbackGasLimit` 300,000 so this does not happen again.
- **Automation is deprecated.** The assignment text asks for Chainlink Automation, but registration is deprecated, so the draw is started with manual `performUpkeep`.
- The old VRF v2 subscription (12606) held about 47.25 LINK. It can be reclaimed by the owner cancelling it.
