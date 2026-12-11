# Fund Me

Assignment 3: build a contract that accepts ETH contributions, records how much each address contributed, and allows only the owner to withdraw the funds.

## Contracts

- **FundMe.sol** — `fund()` accepts ETH (payable). Each contribution is recorded in `addressToAmountFunded` and the sender is added to `funders`. `withdraw()` can only be called by the owner (`onlyOwner`) and sends the whole balance with a low-level `call()`. `fallback()` and `receive()` both call `fund()`, so sending ETH directly also counts as funding.
- **PriceConverter.sol** — library that reads the ETH/USD price from a Chainlink feed and converts an ETH amount to USD.

## The price feed and the $5 minimum

`fund()` only accepts a contribution worth at least **$5** (`MINIMUM_USD = 5e18`). The contract cannot know the ETH price on its own, so it asks Chainlink's ETH/USD feed through `PriceConverter`.

The feed address is **not hardcoded** in the contract. `FundMe` takes it in the constructor and stores it in `s_priceFeed`. That matters because the Sepolia feed address does not exist on a local Anvil chain — if it were hardcoded, `fund()` would revert in tests. Passing it in lets tests use a mock feed instead.

- Sepolia ETH/USD feed: `0x694AA1769357215DE4FAC081bf1f309aDC325306`
- `latestRoundData()` returns the price with 8 decimals. It is multiplied by `1e10` to make 18 decimals.

## Mock feed and deploy script

- **test/mocks/MockV3Aggregator.sol** — a fake Chainlink feed for tests. It always answers a fixed price ($2000, 8 decimals), so tests are fast and do not need Sepolia.
- **script/HelperConfig.s.sol** — picks the right feed. On Sepolia (chain ID 11155111) it returns the real feed address. On Anvil (any other chain) it deploys the mock and returns its address.
- **script/DeployFundMe.s.sol** — deploys `FundMe` with the feed address from `HelperConfig`.

## Tests

```bash
forge test -vv
```

- `testMinimumDollarIsFive` — minimum is $5.
- `testOwnerIsMsgSender` — the deployer is the owner.
- `testPriceFeedVersionIsAccurate` — the mock feed version is 4.
- `testFundFailsWithoutEnoughETH` — funding with 0 ETH reverts.
- `testFundUpdatesFundedDataStructure` — funding records the amount for the sender.
- `testAddsFunderToArrayOfFunders` — the sender is added to `funders`.
- `testOnlyOwnerCanWithdraw` — a non-owner cannot withdraw.
- `testWithdrawWithASingleFunder` — after one funding, the owner withdraws everything and the contract balance is 0.
