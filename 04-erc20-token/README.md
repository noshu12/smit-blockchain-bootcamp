# ERC-20 Token — NoushadAlam (NALAM)

Assignment 4: create a fungible token. Transfer tokens between two wallets, then use approve and transferFrom to let another address spend a limited amount.

## Contract

- **src/NoushadAlam.sol** — an ERC20 token named "NoushadAlam" with symbol "NALAM" and 18 decimals. It inherits OpenZeppelin `ERC20` and `Ownable`. Only the owner can mint new tokens with `mint(address, uint256)`. There is no burn function.

`transfer`, `approve` and `transferFrom` come from OpenZeppelin's ERC20, so they follow the standard exactly:

- **transfer** — move your own tokens to another wallet.
- **approve** — allow another address to spend a limited amount of your tokens.
- **transferFrom** — spend tokens on someone else's behalf, up to the amount they approved.

## Sepolia deployment

- Token (v2, submission): `0x1d7780f1080afe2551ebafc6d1f5cce67d3f26e2` — Sourcify verified, solc 0.8.28.

## Tests

```bash
forge test -vv
```

5 tests, all passing:

- `testNameAndSymbol` — name is "NoushadAlam", symbol is "NALAM", decimals are 18.
- `testMint` — minting 100 tokens gives the receiver 100.
- `testTransfer` — Alice transfers 40 to Bob; Bob has 40, Alice keeps 60.
- `testApproveAndTransferFrom` — Alice approves Bob for 50, Bob moves 50 to himself, and the allowance drops to 0.
- `testOnlyOwnerCanMint` — a non-owner cannot mint (reverts).
