# 04 — ERC20 + ERC721 (NFT Marketplace)

Two assignments in one folder: the ERC20 token and the ERC721 NFT marketplace it powers.

## What lives here

| Assignment | Files |
|---|---|
| ERC-20 Token | `NoushadAlam.sol` — NALAM, standard ERC20 with mint/burn |
| ERC-721 NFT | `nft-marketplace/` — `NoushadNFT.sol` (ERC721), `TokenToNFT.sol`, `ProjectFactory.sol` |

## The rule

**5 NALAM = 1 NFT.** `TokenToNFT` takes 5 NALAM and mints 1 NFT.

## Live proof (Sepolia, Sourcify verified, solc 0.8.28)

- Token `0x3793a734d10825821EB292a3d1e30051D4CC15d6`
- NFT `0x344c4069155e9D3f87E94510F2D8e7da0d2c8E4A`
- TokenToNFT `0xAD2391f156E78eb988291EE1a517e627e92fEc73`

## Note

`NoushadAlam.sol` at this folder root is the marketplace token. The ERC20 v2 submission token is a different file with the same name — keep them separate.
