# Wrapped Ether (WETH)

Assignment 17: ETH ko wrap karke WETH banao — 1 ETH deposit par 1 WETH mint ho, aur aadha unwrap karne par WETH burn ho aur wahi ETH wapas mile.

## WETH kya hai?

ETH khud ERC-20 token **nahi** hai. Is liye jo contracts ERC-20 se kaam karte hain — jaise stablecoin engine, marketplace, lottery — wo seedha ETH nahi le sakte. **WETH ETH ko ERC-20 ki shakal de deta hai.**

```
1 ETH  →  deposit()  →  1 WETH  (ERC-20 token, transfer / approve sab chalta hai)
1 WETH →  withdraw() →  1 ETH   (WETH burn ho jata hai, ETH wapas milta hai)
```

Ye contract canonical **WETH9** jaisa hai — wahi contract jo poori Ethereum DeFi mein use hota hai. Is mein koi fee nahi hai, koi owner nahi hai, aur rate hamesha **1:1** hai.

## Kaise kaam karta hai

1. **Deposit** — `deposit()` ko ETH ke saath bulao (ya seedha contract ko ETH bhej do, `receive()` khud deposit kar dega). Utna hi WETH aap ke `balanceOf` mein aa jata hai, aur `totalSupply` bhi utna hi barh jata hai.
2. **Transfer** — WETH aam ERC-20 ki tarah hai: `transfer()` se bhej sakte ho, `approve()` + `transferFrom()` se kisi contract ko kharch karne ki ijazat de sakte ho. Unlimited approval (`type(uint256).max`) transferFrom se kam nahi hoti — ye WETH9 ka standard pattern hai.
3. **Withdraw (unwrap)** — `withdraw(wad)` bulao: utna WETH burn ho jata hai aur utna hi ETH aap ko wapas mil jata hai. Aadha unwrap bhi kar sakte ho — jaise 1 ETH deposit karke 0.4 WETH burn karo to 0.4 ETH wapas, baaki 0.6 WETH rehta hai.

## Zaroori baatein

- **1:1 peg, hamesha** — contract mein jitna ETH hai, utna hi WETH totalSupply hai. Ye check test mein bhi hai: deposit ke baad `address(weth).balance == totalSupply`.
- **Withdraw mein pehle balance ghatao, phir ETH bhejo** — ye checks-effects-interactions pattern hai, taake reentrancy attack na ho sake. ETH `call{value: ...}` se bheja jata hai (assignment 14 wala low-level call), aur agar ETH bhejna fail ho to pura withdraw revert ho jata hai.
- **WETH ka koi price feed nahi hota** — is ki price hamesha 1 ETH hoti hai, kyun ke har WETH ke peeche 1 ETH contract mein para hota hai. Is liye stablecoin (assignment 18) mein WETH collateral ke tor par use hota hai, aur us ki USD price Chainlink ETH/USD feed se aati hai.
- **`receive()` aur `fallback()`** — seedha ETH bhejne par bhi deposit ho jata hai, koi function call karne ki zaroorat nahi. Yehi wajah hai ke wallet se WETH contract ko ETH bhejna bhi kaam karta hai.
- **Decimals 18** — bilkul ETH jaisi, is liye `1 ether` likhne se 1 WETH milta hai, koi conversion nahi.

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/WETH.sol** | WETH contract: `deposit()`, `withdraw()`, `receive()`, `fallback()`, ERC-20 (`transfer`, `approve`, `transferFrom`, `balanceOf`, `allowance`, `totalSupply`). |
| **test/WETHTest.t.sol** | Foundry tests (see below). |
| **script/DeployWETH.s.sol** | Anvil par deploy karne ka script. |
| **foundry.toml** | Standard config (solc 0.8.38, optimizer 200 runs). |
| **remappings.txt** | Sirf `forge-std` — is folder mein OpenZeppelin use nahi hua. |
| **.env** | Sepolia RPC + chain ID, `WETH_ADDRESS` = `0xB62a97d51d9858DC8Dcbe7B4b14229F39D4212c1` (deploy ke baad bhara gaya). |

## Tests

```bash
forge test -vv
```

`test/WETHTest.t.sol` — 9 tests:

- **testDepositMintsOneToOne** — 1 ETH deposit par 1 WETH milta hai, totalSupply 1, contract balance 1 ETH.
- **testWithdrawReturnsEth** — poora withdraw: 1 WETH burn, 1 ETH wapas, balance aur supply 0.
- **testPartialUnwrap** — PDF ka asal case: 1 ETH deposit, 0.4 WETH burn, 0.4 ETH wapas, baaki 0.6 WETH rehta hai.
- **testDirectEthSendDeposits** — seedha ETH bhejne par (receive) bhi 2 WETH mint hote hain.
- **testTransfer** — WETH aam ERC-20 ki tarah transfer hota hai (1 → 0.7 aur 0.3).
- **testApproveAndTransferFrom** — approve + transferFrom kaam karta hai, allowance kharch ke baad 0.
- **testInfiniteApprovalNotReduced** — unlimited approval transferFrom se kam nahi hoti.
- **testRevertsWhenWithdrawingMoreThanBalance** — balance se zyada withdraw revert karta hai.
- **testRevertsWhenTransferringMoreThanBalance** — balance se zyada transfer revert karta hai.

## Anvil par deploy

```bash
anvil
forge script script/DeployWETH.s.sol --rpc-url http://localhost:8545 --broadcast
```

## Sepolia (live deploy)

Sepolia par deploy ho chuka hai:

- WETH: `0xB62a97d51d9858DC8Dcbe7B4b14229F39D4212c1`
- Transaction: `0xd1b7c8c02177e1c126c36725c1592b0b44e593098bed8c981e23c2faba88e8e2`
- Block: 12323197
- `name()` = "Wrapped Ether", `symbol()` = "WETH", `totalSupply()` = 0 (abhi koi deposit nahi hua)

Deploy karne ka command (dobara deploy karna ho to):

```bash
forge script script/DeployWETH.s.sol --rpc-url $SEPOLIA_RPC_URL --private-key $SIGNER_PRIVATE_KEY --broadcast
```

## Assignment 18 se connection

Stablecoin (assignment 18, `18-stablecoin`) mein WETH collateral hai: user WETH deposit karta hai, engine us ki USD value Chainlink ETH/USD feed se nikalta hai, aur us ke against DSC mint karta hai. WETH samajhna is liye zaroori hai ke stablecoin ka collateral asal mein WETH hi hai, seedha ETH nahi.
