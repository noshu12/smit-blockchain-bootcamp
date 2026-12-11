# 05 — Foundry, Lottery, Multisig, EIP-191, EIP-712, Testing

One Foundry project holding six assignments. They share one `forge` setup, so they live together instead of six half-empty folders.

## What lives here

| Assignment | Files |
|---|---|
| Foundry Setup | `foundry.toml`, `remappings.txt`, `lib/` (forge-std, OpenZeppelin, Chainlink — submodules, not in the repo) |
| Lottery (Chainlink VRF v2) | `src/Raffle.sol`, `src/RaffleUSDC.sol`, `src/MockUSDC.sol`, `script/` |
| Multisig Wallet | `MultiSigWallet-Remix.sol` (2-of-3, Remix) · `src/MultiSigWalletEIP712.sol` (EIP-712 version) |
| EIP-191 | `src/EIP191Signature.sol` · `test/EIP191SignatureTest.t.sol` (2/2 ✅) |
| EIP-712 | `src/MultiSigWalletEIP712.sol` (typed-data signing, 6/6 ✅) |
| Testing | `test/` — `unit/`, `integration/`, `MultiSigWalletEIP712Test.t.sol` |

## How to run

```bash
forge install   # only if lib/ is empty (deps are submodules, not in the repo)
forge test      # all tests
forge test --match-contract EIP191SignatureTest -vv   # just EIP-191
```

## Live proof (Sepolia)

- ETH Raffle `0x4E7c6135225061E0B2199D374c9476Af77826976` — live draw complete
- RaffleUSDC `0xa84A419C113dA396A4aDf0dB3d030e0960aC4F07` — OPEN, 10 USDC entrance
- VRF v2 is dead — new draws must use VRF v2.5 (coordinator `0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B`)
