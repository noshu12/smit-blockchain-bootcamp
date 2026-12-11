# Factory Contract — ProjectFactory

Assignment 7: build a factory that deploys a new ERC-20 token, NFT collection, and marketplace in one transaction. Record their addresses so each creator can find their own projects.

## Contracts

All four contracts live in **src/ProjectFactory.sol**:

- **DynamicToken** — an ERC20 with a custom name, symbol, decimals and supply. The whole supply (`supply × 10 ** decimals`) is minted to the creator at deploy time.
- **DynamicNFT** — an ERC721 collection with a max supply and a starting token ID. Only the owner can mint, and minting stops at the max supply ("Collection full").
- **DynamicMarket** — a marketplace for one collection. The price is set per project (`priceWhole × 10 ** decimals`). `buyNFT()` takes the price in tokens and mints 1 NFT to the buyer. `withdrawTokens()` sends all collected tokens to the owner.
- **ProjectFactory** — `createProject(ProjectConfig)` deploys a token, an NFT collection and a marketplace in **one transaction**, transfers the NFT ownership to the marketplace (so it can mint), records the three addresses in the `projects` array, emits `ProjectCreated`, and returns `(projectId, token, nft, market)`. `getProjectCount()` tells how many projects exist.

The rule is the same as assignment 6: the price is in whole tokens, and buying mints 1 NFT.

## Tests

```bash
forge test -vv
```

3 tests, all passing:

- `testCreateProject` — creates a project; count is 1, token name/symbol/decimals/balance are right, NFT name/max supply are right, market price is right.
- `testBuyNFTFromFactoryProject` — Alice gets tokens, approves the market, buys 1 NFT; `ownerOf(0)` is Alice and the market holds the 5-token payment.
- `testSecondProject` — a second project gets ID 1 and the count becomes 2.

## Sepolia

The factory has not been deployed to Sepolia yet, so there are no contract addresses here.
