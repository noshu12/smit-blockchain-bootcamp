# ERC-721 NFT — NoushadNFT (NNFT)

Assignment 5: mint two NFTs with distinct token IDs. Transfer one to another wallet and use ownerOf to show who owns each token afterward.

## Contract

- **src/NoushadNFT.sol** — an ERC721 token named "NoushadNFT" with symbol "NNFT". It inherits OpenZeppelin `ERC721` and `Ownable`. Only the owner can mint with `mint(address)`, which returns the new token ID. Token IDs start at 0 and increase by 1 for each mint.

`transferFrom` and `ownerOf` come from OpenZeppelin's ERC721, so they follow the standard exactly:

- **mint** — create a new NFT for an address. Only the owner can mint.
- **transferFrom** — move an NFT from one wallet to another.
- **ownerOf** — show who owns a given token ID.

## Sepolia deployment

- NFT: `0x344c4069155e9D3f87E94510F2D8e7da0d2c8E4A` — Sourcify verified, solc 0.8.28.

## Tests

```bash
forge test -vv
```

4 tests, all passing:

- `testNameAndSymbol` — name is "NoushadNFT", symbol is "NNFT".
- `testMintTwoNFTs` — minting twice gives token IDs 0 and 1, both owned by Alice, and her balance is 2.
- `testTransfer` — Alice transfers token 0 to Bob; `ownerOf(0)` is Bob and `ownerOf(1)` is still Alice.
- `testOnlyOwnerCanMint` — a non-owner cannot mint (reverts).
