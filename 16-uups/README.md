# UUPS Upgradeable Proxy

Assignment 16: a counter behind a UUPS proxy, set a value, upgrade to V2 adding a function, and check at the same proxy address that the old value is kept and the new function works.

## UUPS kya hai?

Normal contract deploy karne ke baad us ka code kabhi nahi badalta. UUPS (Universal Upgradeable Proxy Standard, EIP-1822) mein **proxy ka address wahi rehta hai, lekin us ke peeche ka logic contract badal jata hai.** User hamesha proxy se baat karta hai; upgrade hone par bhi us ka address aur us ki storage wahi rehti hai.

```
User → Proxy (ERC1967Proxy, address kabhi nahi badalta)
         ↓ delegatecall
       BoxV1 (implementation) → upgrade → BoxV2 (naya implementation)
```

Ye assignment 15 (`delegatecall`) par bana hai: proxy `delegatecall` se implementation ka code apni storage par chalata hai. Farq ye hai ke UUPS mein **upgrade ka function khud implementation mein hota hai** (`upgradeToAndCall`), proxy mein nahi — is liye proxy halka rehta hai.

## Kaise kaam karta hai

1. **Deploy V1** — `BoxV1` deploy karo, phir `ERC1967Proxy` deploy karo jo V1 ko point karta hai aur `initialize(42)` call karta hai. Proxy ka address hi asal "Box" hai.
2. **Use V1** — proxy se `number()` parho (42), `setNumber()` se value badlo. Sab proxy ki storage mein hota hai.
3. **Upgrade to V2** — `BoxV2` deploy karo, phir proxy se `upgradeToAndCall(BoxV2 address, "")` bulao. Sirf **owner** ye kar sakta hai (`_authorizeUpgrade` mein `onlyOwner` hai).
4. **Check** — wahi proxy address par `number()` abhi bhi purana value dikhata hai (42 — storage nahi badli), aur naya function `increment()` kaam karta hai (42 → 43).

## Zaroori baatein

- **Constructor nahi, `initialize()`** — proxy ke peeche implementation ka constructor nahi chalta (proxy deploy hote waqt implementation ka code `delegatecall` se nahi chalta). Is liye `initialize()` function hoti hai jo ek dafa chalti hai (`initializer` modifier), aur implementation ke constructor mein `_disableInitializers()` lagta hai taake koi seedha implementation ko initialize na kar sake.
- **Storage layout match karna lazmi hai** — V2 mein `number` pehle slot par hona chahiye, bilkul V1 jaisa. Nayi cheezein sirf **neeche** add karo, kabhi beech mein ya order badal kar nahi — warna purani storage kharab ho jayegi.
- **`_authorizeUpgrade`** — ye batata hai ke upgrade ki ijazat kis ko hai. Yahan sirf owner (`onlyOwner`). Agar ye function na ho to koi bhi upgrade kar sakta hai — bahut khatarnak.
- **`proxiableUUID()`** — proxy ke through call karne par revert karta hai (by design — ye sirf implementation ko seedha call karne par kaam karta hai). Ye normal hai, ghabrana nahi.

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/BoxV1.sol** | V1: `number`, `initialize()`, `setNumber()`, `_authorizeUpgrade` (onlyOwner). |
| **src/BoxV2.sol** | V2: V1 ka sab kuch + naya function `increment()`. |
| **test/UUPSTest.t.sol** | Foundry tests (see below). |
| **script/DeployUUPSAnvil.s.sol** | Anvil par deploy karne ka script. |
| **script/uupsDemo.js** | Sepolia demo (ethers v6, NonceManager ke saath). |

## Tests

```bash
forge test -vv
```

`test/UUPSTest.t.sol` — 3 tests:

- **testV1NumberIs42** — proxy deploy hote hi `number()` 42 hota hai (initialize se).
- **testUpgradeToV2KeepsNumber** — V2 par upgrade ke baad wahi proxy address par `number()` abhi bhi 42 hota hai (storage mehfooz), phir `increment()` se 43 ho jata hai (naya function kaam karta hai).
- **testNonOwnerCannotUpgrade** — owner ke ilawa koi upgrade nahi kar sakta (revert hota hai).

## Sepolia (live demo)

Sepolia par deploy ho chuka hai:

- BoxV1: `0x8bFfD094B0e82a2Da843677989298472e3BF033d`
- Proxy: `0x435B16d4b83131A0468f2F18c0FBDA2c65124Fee`
- BoxV2: `0x63B71FCAe465Ca0196696f8ebEaeaE7F7abB2eA4`
- Owner: A1 (`0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978`)

Demo ka result: proxy number 42 (V1 se), upgrade ke baad abhi bhi 42, phir `increment()` se **43**. Implementation ab BoxV2 hai, proxy address wahi hai.

`uupsDemo.js` (ethers v6) ye steps karta hai:

1. BoxV1 deploy karo.
2. ERC1967Proxy deploy karo (`initialize(42)` ke saath).
3. Proxy se `number()` parho — 42.
4. BoxV2 deploy karo, proxy se `upgradeToAndCall` karo.
5. Proxy se `number()` parho — abhi bhi 42, phir `increment()` — 43.

**NonceManager note:** script mein `ethers.NonceManager` use hota hai. Anvil par transactions milliseconds mein hoti hain aur ethers network se nonce 250ms mein sirf ek dafa poochta hai, is liye doosri transaction ko purana nonce mil jata tha ("nonce too low"). NonceManager har transaction ke baad nonce khud ek barha deta hai. Sepolia par ye masla nahi hota, lekin NonceManager se script dono jagah ek jaisi chalti hai.

Chalane ke liye:

```bash
npm install
```

Phir `.env` mein apni key daalo (kabhi commit nahi karni):

```
SIGNER_PRIVATE_KEY=0x...
```

Phir:

```bash
node script/uupsDemo.js
```

## Anvil deploy

```bash
forge script script/DeployUUPSAnvil.s.sol --rpc-url http://localhost:8545 --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 --broadcast
```

Upgrade cast se manually karna hai (Sir ko dikhane ke liye).

## Assignment 15 se farq

Assignment 15 mein proxy sirf `delegatecall` karta tha aur implementation badalna mumkin nahi tha (address constructor mein fix tha). Yahan UUPS mein **implementation badla ja sakta hai** — proxy ka address aur storage wahi rehte hain, sirf logic badalta hai. Isi liye UUPS ko upgradeable proxy kehte hain.
