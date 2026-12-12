# EIP-712 — Typed Structured Data

Assignment 12: define a payment message with a recipient and amount. Sign it with a domain that identifies the chain and verifying contract, then verify the signature on-chain.

## EIP-712 kya hai?

EIP-191 mein hum ne ek plain-text message sign kiya tha — bas ek hash aur ek prefix. EIP-712 us se ek qadam aage hai: ye **structured data** sign karta hai, matlab message ke har field ka naam aur type pehle se tay hota hai.

EIP-712 ke 2 hisse hain:

1. **Domain** — ye batata hai ke signature kis chain aur kis contract ke liye hai. Domain mein ye cheezein hoti hain:
   - `name` — is contract ka naam, yahan `"EIP712Payment"`
   - `version` — `"1"`
   - `chainId` — jis chain par contract hai (Sepolia ke liye 11155111)
   - `verifyingContract` — is contract ka address
2. **Message (typed data)** — jo data sign karna hai, us ka type aur fields. Yahan message sirf 2 fields ka hai:
   - `to` — recipient (kis ko paise bhejne hain)
   - `amount` — kitne paise (wei mein)

Domain is liye zaroori hai ke ek hi signature kisi aur chain ya kisi aur contract par dobara use na ho sake. Agar chain ya contract badal jaye to domain separator badal jata hai, aur purana signature invalid ho jata hai. Yehi wajah hai ke EIP-712, EIP-191 se zyada safe hai.

## Contract

| File | What it does |
|------|--------------|
| **src/EIP712Payment.sol** | The EIP-712 payment contract. Defines the `Payment` message (`to`, `amount`), builds the EIP-712 digest, recovers the signer, and executes the payment. |

### Kaise kaam karta hai

1. **Message define karo** — `Payment` struct mein sirf 2 fields hain:
   ```
   struct Payment {
       address to;
       uint256 amount;
   }
   ```
   Is ka typehash hai `keccak256("Payment(address to,uint256 amount)")`.
2. **Digest banao** — `getPaymentHash(to, amount)` pehle struct ko hash karta hai, phir `_hashTypedDataV4` us ke saath domain separator jor kar final digest banata hai. Ye digest hi sign hota hai.
3. **Sign karo (off-chain)** — payer apni private key se is digest ko sign karta hai. Wallet mein ye ek readable typed-data prompt ke tor par dikhta hai, na ke ek ajeeb hex string.
4. **Verify karo (on-chain)** — `verifyPayment(to, amount, signature)` digest se `ECDSA.recover` ke zariye signer ka address nikaalta hai. Agar signer `owner` hai to signature sahi hai.
5. **Execute karo** — `executePayment(to, amount, signature)` pehle verify karta hai ke signer owner hai, phir contract ke balance se `amount` ETH recipient ko bhej deta hai aur `PaymentExecuted` event emit karta hai.

### Domain kya pehchanta hai

`eip712Domain()` se ye check kar sakte hain:
- `name` = `"EIP712Payment"`, `version` = `"1"`
- `chainId` = is chain ka ID (Sepolia: 11155111)
- `verifyingContract` = is contract ka address

## Tests

```bash
forge test -vv
```

`test/EIP712PaymentTest.t.sol` — 5 tests:

- **testVerifyPaymentReturnsCorrectSigner** — owner ke sign kiye hue payment ka signer verify karne par owner ka address milta hai.
- **testExecutePaymentSendsEthToRecipient** — sahi signature se payment execute hoti hai, recipient ko ETH milta hai aur `PaymentExecuted` event emit hota hai.
- **testExecutePaymentRevertsWithWrongSigner** — kisi aur (non-owner) ki signature se payment execute nahi hoti, revert hota hai.
- **testTamperedAmountFailsVerification** — 1 ether ke liye sign ki hui signature ko 2 ether par verify karo to signer owner nahi nikalta — matlab amount badalne se signature invalid ho jata hai.
- **testDomainIdentifiesChainAndContract** — domain mein chainId aur verifyingContract sahi hain, is liye signature sirf is chain aur is contract ke liye valid hai.

## Scripts

| Script | What it does |
|--------|--------------|
| **script/DeployEIP712Payment.s.sol** | Deploys the contract. The deployer becomes the `owner` (the payer whose signature can execute payments). |

## Sepolia

Sepolia deployment is **pending** — it has not been deployed yet.

## Assignment 10 se farq

Assignment 10 (multisig) mein bhi EIP-712 use hota hai, lekin wahan message `Transaction(address to, uint256 value, bytes data, uint256 nonce)` hai — us mein `data` aur `nonce` bhi hain, aur 2 owners ki signatures chahiye hoti hain. Yahan assignment 12 mein message sirf `Payment(address to, uint256 amount)` hai — sirf recipient aur amount — aur ek hi signature (owner ki) kaafi hai. Yehi PDF ki requirement hai: ek simple payment message, domain se sign, on-chain verify.

## Note — replay protection

Is contract mein message mein `nonce` nahi hai, kyun ke PDF mein sirf recipient aur amount manga gaya hai. Production mein replay se bachne ke liye message mein nonce shamil karna chahiye — wo pattern assignment 10 (multisig, nonce) aur assignment 13 (EIP-3009, nonce) mein dikhaya gaya hai.
