# Multisignature Wallet — 2-of-3 (EIP-712)

Assignment 10: build a wallet with three owners that requires two distinct approvals to send a payment. Show that one approval is insufficient and that a completed payment can execute only once.

## Multisig kya hai?

A normal wallet has **one** owner — whoever holds the key can move all the funds. A multisig wallet has **multiple owners** and needs a minimum number of them to approve before any payment goes out. Here: **3 owners, 2 approvals required** (2-of-3). One owner alone can never move funds.

This is how real teams protect a treasury: no single person can drain it, and if one owner loses their key, the other two can still operate the wallet.

## Two versions in this folder

| File | What it is |
|------|-----------|
| **MultiSigWallet-Remix.sol** | The original Remix version. Owners approve **on-chain** by calling `confirmTransaction`, and the payment executes after 2 confirmations. |
| **src/MultiSigWalletEIP712.sol** | The Foundry version. Owners sign **off-chain** with EIP-712 typed data, and anyone submits the signatures in one `executeTransaction` call. No gas for approving. |

## How the EIP-712 version works

1. **Deploy** — give 3 owner addresses and `numConfirmationsRequired = 2`. The contract stores the owners and sets `nonce = 0`.
2. **Sign (off-chain)** — each owner signs the transaction with EIP-712 typed data. The domain is `EIP712("MultiSigWallet", "1")` and the type is:
   ```
   Transaction(address to, uint256 value, bytes data, uint256 nonce)
   ```
   `getTransactionHash(to, value, data, nonce)` gives the digest to sign.
3. **Execute (on-chain)** — anyone calls `executeTransaction(to, value, data, signatures)` with the collected signatures. The contract:
   - recovers each signer with `ECDSA.recover`,
   - checks every signer **is an owner**,
   - rejects **duplicate** signatures (the same owner signing twice does not count as two approvals),
   - requires at least **2** valid signatures,
   - increments the `nonce` **before** executing (so the same signatures can never be replayed),
   - sends the payment with a low-level `call`.
4. **Replay protection** — the `nonce` is part of the signed message. After a payment executes, the nonce increases, so the old signatures become useless for the next payment.

## Tests

```bash
forge test -vv
```

`test/MultiSigWalletEIP712Test.t.sol` — 6 tests:

- **testExecuteETHWithTwoSignatures** — two owners sign, the ETH payment executes.
- **testCannotExecuteWithOneSignature** — one signature is not enough, it reverts.
- **testNonOwnerSignatureReverts** — a signature from a non-owner is rejected.
- **testDuplicateSignatureReverts** — the same owner signing twice does not count as two approvals.
- **testReplayReverts** — after a payment executes, the same signatures cannot be used again (nonce moved).
- **testExecuteTokenTransfer** — the wallet can also send ERC-20 tokens, not just ETH.

## Scripts

**script/DeployMultiSigWalletEIP712Anvil.s.sol** — deploys the multisig on Anvil for local testing.

**script/DeployMultiSigWalletEIP712Sepolia.s.sol** — deploys the multisig on Sepolia with the 3 Sepolia owners (A1, A2, A3) and threshold 2.

## Sepolia

Deployed on Sepolia on 2026-12-12:

- **MultiSigWalletEIP712:** `0xB30C6B50dC3DBBFe622cCe027cCF8294681222a9` (deploy tx `0xda4948892144d050399cc40c98fd0106b7652d6ebce8ec42b600c783031fa6c3`, block 12317731)
- **Owners (3):** A1 `0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978`, A2 `0x0C3c0841AecE5F151b425a77cCF2E1D69d7012C1`, A3 `0xDeE6B6a0817C9f9014E673fd482587665A252DA1`
- **Threshold:** 2 of 3

## Note

Assignment 12 (EIP-712) uses the same contract and the same signing pattern. The EIP-712 signing itself is the core of that assignment; this folder is the multisig that uses it.
