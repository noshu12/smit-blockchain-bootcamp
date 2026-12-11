# Foundry Development, Testing, and Deployment — Counter

Assignment 8: use Forge to build a contract and test a successful call and a call that should revert. Deploy it locally with Anvil, read its state with Cast, then run the deployment script on a testnet.

## What is Foundry?

Foundry is a toolkit for Ethereum development. It has three main tools, and this assignment uses all three:

- **Forge** — builds, tests and deploys contracts. `forge build` compiles, `forge test` runs tests, `forge script` runs a deployment script.
- **Cast** — a command-line tool for talking to a chain. Read state with `cast call`, send a transaction with `cast send`.
- **Anvil** — a local Ethereum node for testing. It starts instantly and comes with 10 test accounts, each funded with 10000 ETH.

## The contract

**src/Counter.sol** — a simple counter that stores one number.

| Function | What it does |
|----------|--------------|
| `number()` | Reads the stored number. It is `public`, so Solidity creates a free getter for it. |
| `setNumber(uint256)` | Sets the number to any value. |
| `increment()` | Adds 1 to the number. |
| `decrement()` | Subtracts 1. Reverts with "Cannot decrement below zero" if the number is already 0. |

`setNumber`, `increment` and `decrement` change state, so each one needs a signed transaction and costs gas. Reading `number()` is free — it is a `view` call that does not change anything.

## Tests

**test/CounterTest.t.sol** — 5 tests. Run them with:

```bash
forge test -vv
```

### Successful calls

- `testSetNumber` — `setNumber(42)`, then `number()` is 42.
- `testIncrement` — from 0, `increment()` makes it 1.
- `testDecrement` — from 5, `decrement()` makes it 4.

### A call that should revert

- `testDecrementRevertsAtZero` — the number starts at 0, so `decrement()` reverts with "Cannot decrement below zero". `vm.expectRevert` tells the test to expect that revert, so the test passes when the call fails as it should.

### Fuzz test

- `testFuzzSetNumber(uint256 x)` — Forge runs this with 256 random values of `x` and checks that `setNumber(x)` always stores exactly `x`. This is how you test a function against many inputs instead of one.

## Deploy locally with Anvil

Start Anvil in a separate terminal. It keeps running while you work:

```bash
anvil
```

Anvil prints 10 test accounts with their private keys. Use the first account's private key for the commands below. Those keys are Anvil's built-in test keys — they only work on your local Anvil, never on a real chain.

Deploy the counter to Anvil:

```bash
forge script script/DeployCounter.s.sol --rpc-url http://127.0.0.1:8545 --private-key <ANVIL_PRIVATE_KEY> --broadcast
```

The script prints the deployed counter address. Copy it for the Cast commands.

## Read state with Cast

Read the number (replace `<COUNTER_ADDRESS>` with the deployed address):

```bash
cast call <COUNTER_ADDRESS> "number()" --rpc-url http://127.0.0.1:8545
```

Set the number to 42:

```bash
cast send <COUNTER_ADDRESS> "setNumber(uint256)" 42 --rpc-url http://127.0.0.1:8545 --private-key <ANVIL_PRIVATE_KEY>
```

Read it again — it should now be 42:

```bash
cast call <COUNTER_ADDRESS> "number()" --rpc-url http://127.0.0.1:8545
```

## Deploy to Sepolia (testnet)

The RPC URL and keys come from `.env`. Load them first, then run the script against Sepolia:

```bash
set -a; source .env; set +a
forge script script/DeployCounter.s.sol --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --broadcast --verify --etherscan-api-key $ETHERSCAN_API_KEY
```

Never commit `.env` to GitHub — it is in `.gitignore` for that reason.
