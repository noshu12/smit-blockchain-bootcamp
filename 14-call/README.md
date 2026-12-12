# Low-Level Call — `call()`

Assignment 14: contract A calls contract B, check the success flag, read the returned data, and inspect B's storage.

## Low-level `call()` kya hai?

Normal (high-level) call mein aap doosre contract ka function seedha naam se bulate hain, jaise `receiver.setNumber(42)`. Low-level `call()` mein aap khud data banate hain aur bhejte hain:

```solidity
(bool success, bytes memory data) = target.call(
    abi.encodeWithSignature("setNumber(uint256)", 42)
);
```

- **`success`** — ek flag: `true` matlab call kaam kar gayi, `false` matlab fail hui. Low-level call kabhi khud revert nahi karta — fail hone par `success = false` milta hai, aur aap ko khud check karna hota hai (is liye `require(success, ...)` lagta hai).
- **`data`** — jo kuch B ne return kiya, raw bytes ki shakal mein. Use `abi.decode(data, (uint256))` se parha jata hai.
- **`abi.encodeWithSignature`** — function ka naam + arguments ko woh bytes banata hai jo EVM samajhta hai (pehle 4 bytes function selector, phir arguments).

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/CallDemo.sol** | Do contracts: `CallReceiver` (B — jise call kiya jata hai) aur `CallDemo` (A — jo `call()` use karta hai). |
| **test/CallTest.t.sol** | Foundry tests (see below). |
| **callDemo.js** | Sepolia demo (ethers v6) — JS se low-level call aur `CallDemo` ka use. |

## Contracts

**CallReceiver (B)** — `number` aur `receivedEth` storage rakhta hai, `setNumber(uint256)` function hai, aur `receive()` hai jo ETH aane par `receivedEth` badhata hai.

**CallDemo (A)** — teen functions:

- **`callSetNumber(address _target, uint256 _num)`** — `call()` se B ka `setNumber` bulata hai. `abi.encodeWithSignature("setNumber(uint256)", _num)` se data banata hai, `success` check karta hai.
- **`callSendEth(address payable _to)`** — `call{value: msg.value}("")` se ETH bhejta hai. Khali data (`""`) matlab koi function nahi — sirf ETH bhejna hai, B ka `receive()` trigger hota hai.
- **`callGetNumber(address _target)`** — `call()` se B ka `number()` bulata hai, return data ko `abi.decode(data, (uint256))` se parhta hai.

## Tests

```bash
forge test -vv
```

`test/CallTest.t.sol` — 4 tests:

- **testCallSetNumber** — A, B ko `call()` se `setNumber(42)` bulata hai; `success` true hota hai aur B ka `number` 42 ho jata hai (B ki storage inspect ki gayi).
- **testCallGetNumber** — `call()` ka return data `abi.decode` se parha jata hai; value 99 wapas milti hai.
- **testCallSendEth** — `call{value}` se 1 ETH bheja jata hai; B ka `receivedEth` 1 ETH aur B ka balance 1 ETH hota hai.
- **testFailedCallReverts** — `callSetNumber` ko aise target par bulaya jata hai jis ke paas `setNumber` nahi hai; `success` false hota hai aur `require` revert karta hai — yehi dikhata hai ke success flag check karna zaroori hai.

## Sepolia (live demo)

Sepolia par deploy ho chuka hai:

- CallReceiver: `0xD1af667758c27984797aB5f0e00e6FA6c2Ee60a0`
- CallDemo: `0xff25CD4ae02E5bb3F7F848F2D184C0fEF47CE600`

`callDemo.js` (ethers v6) dono contracts deploy karta hai aur ye steps karta hai:

1. JS se low-level call: `sendTransaction({ to, data })` se `setNumber(42)` — number 42 hota hai.
2. 0.05 ETH bhejna — `receivedEth` badhta hai.
3. Read-only call: `provider.call` se `number()` parhna (koi transaction nahi, koi gas nahi).
4. Solidity ka `call()`: `demo.callSetNumber(receiver, 99)` — number 99 hota hai.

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
node callDemo.js
```

## Note: `delegateCallDemo.js` kyun nahi hai

`07-call` mein `delegateCallDemo.js` ki ek copy thi, jo `08-delegatecall` wali copy se **bilkul identical** thi. Wo file assignment 15 (delegatecall) ki hai, is liye is folder se hata di gayi hai — us ki asli copy `08-delegatecall` (baad mein `15-delegatecall`) mein hai.
