# EIP-191 — Signed Data

Assignment 11: sign a message using EIP-191, then verify it on-chain.

## EIP-191 kya hai?

EIP-191 is a standard for signing a message off-chain (wallet se) and verifying the signature on-chain (contract se). The key idea is a **prefix** that is added before the message:

```
"\x19Ethereum Signed Message:\n32" + messageHash
```

The prefix matters because it stops a signed message from ever being replayed as a transaction. A raw message hash could look like a transaction hash — the prefix makes the signed data clearly different, so a signature over a message can never be used to move funds.

## Signature ka format

An ECDSA signature is **65 bytes** in total:

| Part | Size | Kya hai |
|------|------|---------|
| `r` | 32 bytes | Signature ka pehla hissa |
| `s` | 32 bytes | Signature ka dusra hissa |
| `v` | 1 byte | Recovery id (27 ya 28) |

`r + s + v = 65 bytes`. Agar signature 65 bytes ki nahi hai, to wo invalid hai.

## Contract

**src/EIP191Signature.sol** — three functions:

| Function | Kya karta hai |
|----------|---------------|
| `getEthSignedMessageHash(bytes32)` | Message hash par EIP-191 prefix lagata hai aur `keccak256` karta hai. |
| `recoverSigner(bytes32, bytes)` | Signature ko `r`, `s`, `v` mein split karta hai aur `ecrecover` se signer ka address wapas karta hai. |
| `splitSignature(bytes)` | 65-byte signature ko `r` (32), `s` (32) aur `v` (1) mein todta hai. |

## Test

```bash
forge test -vv
```

`test/EIP191SignatureTest.t.sol` — 2 tests:

- **testRecoverSigner** — `vm.sign` se message sign karta hai (key `0xA11CE`), phir on-chain `recoverSigner` signer ka address wapas karta hai. Signature ki length 65 hoti hai.
- **testWrongMessageDoesNotRecoverSigner** — wahi signature kisi aur message par use karo to signer recover nahi hota. Ye dikhata hai ke signature sirf usi message ke liye valid hai jis par sign hua tha.

## Flow (asaan alfaz)

1. Message ka hash banao: `keccak256("Hello EIP-191")`.
2. Us par EIP-191 prefix lagao: `getEthSignedMessageHash`.
3. Wallet se us hash par sign karo (off-chain). Signature 65 bytes ki hoti hai.
4. Contract ko signature do: `recoverSigner` se signer ka address milta hai.
5. Agar address signer se match kare, to message asli hai.

## Note

EIP-191 is a **test-only** demo in this folder — is ka koi Sepolia deployment nahi hai. Is ka real use multisig (assignment 10) aur EIP-712 (assignment 12) mein hota hai, jahan signatures se approvals verify hote hain.
