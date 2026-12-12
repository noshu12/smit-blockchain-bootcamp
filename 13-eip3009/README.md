# EIP-3009 — Transfer with Authorization

Assignment 13: have a token holder sign a transfer with a recipient, amount, validity window, and unique nonce. Use a second wallet to submit it and pay gas. Confirm that the authorization works only once.

## EIP-3009 kya hai?

Normal ERC-20 transfer mein jo banda paise bhejta hai, wohi transaction bhejta hai aur wohi gas deta hai. EIP-3009 mein ye ulta hai: **token holder sirf sign karta hai (off-chain, bina gas ke), aur koi doosra wallet (relayer) us signature ko on-chain submit karta hai aur gas deta hai.** Ise "gasless transfer" kehte hain.

Ye EIP-712 par bana hai. Authorization ek typed message hai:

```
TransferWithAuthorization(
    address from,      // kis ke paise hain (holder)
    address to,        // kis ko milne hain (recipient)
    uint256 value,     // kitne (token ke base units mein)
    uint256 validAfter,  // is waqt se pehle valid nahi
    uint256 validBefore, // is waqt ke baad valid nahi
    bytes32 nonce      // unique nonce — ek dafa use hone ke baad khatam
)
```

Is ka typehash hai:
```
keccak256("TransferWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)")
```

## Kaise kaam karta hai

1. **Sign (off-chain)** — holder apni private key se authorization ka EIP-712 digest sign karta hai. Is mein na gas lagta hai, na transaction bhejta hai. Validity window (`validAfter` → `validBefore`) aur unique `nonce` message ke andar hote hain.
2. **Submit (on-chain)** — relayer (doosra wallet) signed authorization ko `transferWithAuthorization` mein bhejta hai aur gas deta hai.
3. **Verify (contract)** — contract ye check karta hai:
   - nonce pehle use nahi hua (warna revert — authorization sirf ek dafa chalti hai),
   - abhi `validAfter` ke baad aur `validBefore` se pehle hai (warna revert),
   - signature holder ki hai (ECDSA recover se — warna revert).
4. **Transfer** — sab theek ho to contract holder se recipient ko tokens bhej deta hai aur nonce ko "used" mark kar deta hai. Dobara wahi authorization bhejo to revert hoga.

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/MockEIP3009Token.sol** | A local mock of USDC's EIP-3009 behaviour (ERC-20 + EIP-712, 6 decimals, domain version "2"). Implements `transferWithAuthorization` and `authorizationState`, plus a `getTransferAuthorizationHash` helper for signing. |
| **test/EIP3009Test.t.sol** | Foundry tests for the full flow (see below). |
| **transferWithAuthorization.js** | The live Sepolia demo (ethers v6). Signs two authorizations off-chain and has the relayer submit them on real Sepolia USDC. |
| **package.json** | Node dependencies for the Sepolia demo (`ethers` v6, `dotenv`). |

## Tests

```bash
forge test -vv
```

`test/EIP3009Test.t.sol` — 6 tests:

- **testRelayerSubmitsSignedAuthorization** — holder sign karta hai, relayer submit karta hai aur gas deta hai; transfer hota hai, balances update hote hain, nonce used mark hota hai.
- **testAuthorizationWorksOnlyOnce** — wahi authorization dobara submit karo to revert hota hai (`AuthorizationAlreadyUsed`) — PDF ki "works only once" requirement.
- **testWrongSignerReverts** — kisi aur ki signature se transfer nahi hota (`InvalidSignature`).
- **testExpiredAuthorizationReverts** — `validBefore` guzar jaye to revert hota hai (`AuthorizationExpired`).
- **testNotYetValidAuthorizationReverts** — `validAfter` se pehle submit karo to revert hota hai (`AuthorizationNotYetValid`).
- **testRelayerFeeSecondAuthorization** — Sepolia demo wala split: 10 USDC mein se 9 receiver ko, 1 relayer ko fee — do alag authorizations, do alag nonces.

## Sepolia (live demo)

Real Sepolia USDC (`0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238`, 6 decimals, domain name `"USDC"`, version `"2"`, chain ID 11155111) par gasless transfer **2026-11-25** ko ho chuka hai:

- Tx: `0x50ab58e7607df619d1c400a08d6adeb7060d2027fab778ac9c4dad08ce911902`
- 10 USDC total: receiver ko 9, relayer ko 1 (fee) — ek authorization mein sirf ek recipient ho sakta hai, is liye split ke liye do authorizations sign ki gayin.

Sepolia demo chalane ke liye (`transferWithAuthorization.js`):

```bash
npm install
```

Phir `.env` mein ye daalo (keys apni daalni hain, kabhi commit nahi karni):

```
SIGNER_PRIVATE_KEY=0x...
RELAYER_PRIVATE_KEY=0x...
RECEIVER=0x...
AMOUNT=10
FEE=1
```

Phir:

```bash
node transferWithAuthorization.js
```

## Assignment 12 se farq

Assignment 12 (EIP-712) mein message sirf recipient + amount ka tha aur ek signature se payment execute hoti thi. Yahan EIP-3009 mein message mein **validity window aur nonce** bhi hain, aur **doosra wallet submit karta hai** — holder khud transaction nahi bhejta. Nonce hi hai jo authorization ko "sirf ek dafa" chalata hai.
