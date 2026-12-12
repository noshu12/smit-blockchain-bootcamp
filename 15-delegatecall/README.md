# Delegatecall — `delegatecall()`

Assignment 15: contract A runs contract B's code with matching storage layouts, compare the stored values, and record which address the delegated code sees as `msg.sender`.

## `delegatecall()` kya hai?

`call()` mein B ka code B ki storage par chalta hai. `delegatecall()` mein **B ka code A ki storage par chalta hai** — code B ka, storage A ki, aur `msg.sender` wahi rehta hai jo A ko call karne wala tha.

Ek line mein: **Logic contract ka code, Proxy contract ka storage.**

```
call():         Proxy → Logic.setNumber(42)   → Logic.number = 42  (Logic ki storage)
delegatecall(): Proxy → Logic.setNumber(42)   → Proxy.number = 42  (Proxy ki storage)
```

## Storage layout — sab se zaroori baat

`delegatecall` mein B ka code A ke storage slots par chalta hai, is liye **dono contracts ki storage layout match karni lazmi hai** — slot 0 par dono mein wahi cheez honi chahiye:

| Slot | Logic | Proxy |
|------|-------|-------|
| 0 | `uint256 number` | `uint256 number` |
| 1 | — | `address implementation` |

Agar layout match na kare to Logic ka code galat slot par likh dega aur Proxy ki storage kharab ho jayegi (jaise `implementation` address overwrite ho jaye). Isi liye upgradeable proxies (UUPS, assignment 16) mein storage layout ka khaas khayal rakha jata hai.

## `msg.sender` — farq

- **delegatecall:** Logic ka code `msg.sender` mein **original caller** ko dekhta hai (jis ne Proxy ko call kiya tha) — Proxy beech mein nahi aata.
- **normal call:** Logic ka code `msg.sender` mein **Proxy** ko dekhta hai (kyun ke Proxy hi Logic ko call kar raha hai).

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/DelegateCallDemo.sol** | Do contracts: `Logic` (code) aur `Proxy` (storage + delegatecall/call). |
| **test/DelegateCallTest.t.sol** | Foundry tests (see below). |
| **script/DeployDelegateCallAnvil.s.sol** | Anvil par deploy karne ka script. |
| **delegateCallDemo.js** | Sepolia demo (ethers v6). |

## Contracts

**Logic** — `number` (slot 0), `setNumber(uint256)` function, aur `whoAmI()` jo `msg.sender` return karta hai.

**Proxy** — `number` (slot 0, Logic se match), `implementation` (slot 1, Logic ka address). Chaar functions:

- **`setNumberViaDelegatecall(uint256)`** — `implementation.delegatecall(...)` se Logic ka code Proxy ki storage par chalata hai.
- **`setNumberViaCall(uint256)`** — `implementation.call(...)` se normal call karta hai (farq dikhane ke liye).
- **`getSenderViaDelegatecall()`** — delegatecall se `whoAmI()` bulata hai; Logic ka code original caller ko `msg.sender` dekhta hai.
- **`getSenderViaCall()`** — normal call se `whoAmI()` bulata hai; Logic ka code Proxy ko `msg.sender` dekhta hai.

## Tests

```bash
forge test -vv
```

`test/DelegateCallTest.t.sol` — 4 tests:

- **testDelegateCallChangesProxyStorage** — delegatecall(42): Proxy ka number 42 hota hai, Logic ka 0 rehta hai.
- **testCallChangesLogicStorage** — call(99): Logic ka number 99 hota hai, Proxy ka 0 rehta hai.
- **testDelegateCallThenCall** — pehle delegatecall(42), phir call(99): Proxy 42, Logic 99.
- **testDelegatecallSeesOriginalCaller** — delegatecall mein `msg.sender` original caller (test contract) hota hai, normal call mein `msg.sender` Proxy hota hai.

## Sepolia (live demo)

Sepolia par deploy ho chuka hai:

- Logic: `0x6Bbf25229E25652E81dA0aA49D87F7Aff1e91Df9`
- Proxy: `0x3554FdBf3f2BfCa9B4bE3bd6119dF095528d4D8D`

Demo ka result: Proxy number 42 (delegatecall se), Logic number 99 (call se).

`delegateCallDemo.js` (ethers v6) dono contracts deploy karta hai aur ye steps karta hai:

1. `Proxy.setNumberViaDelegatecall(42)` — Proxy.number() = 42, Logic.number() = 0.
2. `Proxy.setNumberViaCall(99)` — Proxy.number() = 42 (unchanged), Logic.number() = 99.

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
node delegateCallDemo.js
```

## Anvil deploy

```bash
forge script script/DeployDelegateCallAnvil.s.sol --rpc-url http://localhost:8545 --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 --broadcast
```

## Assignment 14 se farq

Assignment 14 (`call()`) mein B ka code B ki storage par chalta hai. Yahan (`delegatecall()`) B ka code **A ki storage** par chalta hai — is liye storage layout match karna lazmi hai, aur `msg.sender` bhi alag hota hai. Yehi mechanism UUPS upgradeable proxies (assignment 16) ki buniyad hai.
