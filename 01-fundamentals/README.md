# Blockchain Fundamentals — Notes

Short notes from the start of the journey. The "why" behind everything in this repo.

## What is a blockchain?

A **distributed ledger** — a chain of blocks where each block holds a batch of records (transactions) and a link to the block before it. That link is a **hash** — a fingerprint of the previous block's data. Change one old record and every fingerprint after it breaks, so history can't be quietly rewritten.

There is no single company or server that owns the ledger. Thousands of independent computers (nodes) each keep a full copy, and they all agree on the same history.

## What is inside a block?

- **Transactions** — the records (who sent what to whom).
- **Previous block's hash** — the full fingerprint of the block before it. This is what links the chain.
- **Timestamp** — when the block was created.
- **Nonce** — the number that is changed to find a valid block.
- **Merkle root** — a single hash that represents all the transactions in this block.

## The four ideas that matter

1. **Decentralization** — no single company or server owns the ledger. Thousands of independent computers (nodes) each keep a copy.
2. **Immutability** — once a block is confirmed and buried under newer blocks, changing it means redoing all the work after it. Practically impossible. This is a property of the **blockchain**, not of a smart contract.
3. **Transparency** — anyone can read the ledger and verify a transaction themselves. Trust comes from math and open verification, not from a brand name.
4. **Consensus** — nodes agree on which block is next (e.g. proof-of-stake on Ethereum). No central authority decides what is true.

## Bitcoin vs Ethereum

- **Bitcoin** — a digital coin / payment system only. It moves value from one person to another.
- **Ethereum** — a smart contract platform. It runs code (smart contracts) on the ledger, not just payments.

## Why this matters for everything after

- A **smart contract** is just code that lives on this ledger and runs exactly as written — no one can stop it or change it mid-way.
- A **token** (ERC20) is a balance recorded on the ledger. An **NFT** (ERC721) is a unique record on the same ledger.
- A **signature** (EIP-191 / EIP-712 / EIP-3009) is how a person proves "I approved this" without giving away their private key.
- A **proxy** (UUPS) is how a contract can be upgraded while its address and data stay exactly where they were.

> One line to remember: **the blockchain is a shared notebook that nobody owns, nobody can erase, and everybody can check.**
