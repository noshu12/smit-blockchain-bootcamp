# NFT Marketplace — TokenToNFT

Assignment 6: build the class minting marketplace. A user approves five ERC-20 tokens, pays them to the marketplace, and receives one newly minted NFT. Check the payment and the owner of the new token ID.

## Contract

- **src/TokenToNFT.sol** — the marketplace. `buyNFT()` takes 5 NALAM (`PRICE = 5 * 10 ** 18`) from the buyer with `transferFrom` and mints 1 new NFT to them. `withdrawTokens()` sends all collected tokens to the owner and can only be called by the owner ("Only owner").
- **src/NoushadAlam.sol** and **src/NoushadNFT.sol** — copies of the ERC-20 token and the ERC-721 NFT, kept here only for testing. Foundry cannot import contracts from a sibling folder, so the test uses these copies. The real contracts live in `04-erc20-token` and `05-erc721-nft`.

The rule is: **5 NALAM = 1 NFT**.

For `buyNFT()` to work, the marketplace must own the NFT contract (the NFT's `mint` is `onlyOwner`). In the test this is done in `setUp()` with `nft.transferOwnership(address(market))`.

## Sepolia deployment

- Token: `0x3793a734d10825821EB292a3d1e30051D4CC15d6`
- NFT: `0x344c4069155e9D3f87E94510F2D8e7da0d2c8E4A`
- Marketplace (TokenToNFT): `0xAD2391f156E78eb988291EE1a517e627e92fEc73`

All three are Sourcify verified, solc 0.8.28.

> Sepolia note: the NFT ownership transfer to the marketplace has not been done on Sepolia yet, so `buyNFT` would revert there until that step is done.

## Tests

```bash
forge test -vv
```

4 tests, all passing:

- `testBuyNFT` — Alice approves 5, buys 1 NFT; `ownerOf(0)` is Alice, the market holds 5 tokens, Alice keeps 95.
- `testBuyWithoutApprovalReverts` — buying without approval reverts.
- `testWithdrawTokens` — after a buy, the owner withdraws; the owner gets 5 tokens and the market holds 0.
- `testOnlyOwnerCanWithdraw` — a non-owner cannot withdraw (reverts with "Only owner").
