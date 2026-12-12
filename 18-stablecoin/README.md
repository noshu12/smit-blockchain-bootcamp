# Collateral-Backed Stablecoin (DSC)

Assignment 18: follow the Patrick Collins project — deposit collateral, value it with a Chainlink price feed, and mint a dollar-targeting stablecoin. Show how a price drop changes a borrower's health factor and when liquidation becomes possible.

## DSC kya hai?

DSC (DecentralizedStableCoin) ek **crypto-collateralized stablecoin** hai, DAI ki tarah — **USDC ki tarah fiat-backed nahi hai.** Is ka matlab:

- Dollar bank mein nahi pada — **crypto collateral (WETH aur WBTC)** smart contract mein lock hota hai.
- Har DSC ke peeche **$1 se zyada collateral** hota hai (200% overcollateralized target), taake agar crypto ki price gire to bhi DSC $1 ka rahe.
- Koi central company nahi hai — sab kuch on-chain rules se chalta hai.

## Kaise kaam karta hai

1. **Deposit collateral** — user WETH ya WBTC deposit karta hai. Collateral ki dollar value Chainlink price feed se nikalti hai (ETH/USD aur BTC/USD feeds).
2. **Mint DSC** — user apne collateral ke against DSC mint karta hai. Rule: **health factor 1 se kam nahi hona chahiye.** Health factor = (collateral value × 50%) ÷ DSC minted. 50% liquidation threshold hai, is liye asal mein 200% collateral chahiye.
3. **Price drop** — agar ETH ki price girti hai to collateral ki value girti hai, health factor girta hai. Jab health factor **1 se neeche** jata hai to position liquidate ho sakti hai.
4. **Liquidation** — koi bhi liquidator us position ka DSC jala kar (burn karke) collateral le sakta hai, aur us ko **10% bonus** milta hai. Is se system hamesha overcollateralized rehta hai.
5. **Redeem / Burn** — user DSC burn karke apna collateral wapas le sakta hai.

## Is folder mein kya hai

| File | What it is |
|------|-----------|
| **src/DecentralizedStableCoin.sol** | DSC token (ERC-20). Sirf DSCEngine mint/burn kar sakta hai (owner = DSCEngine). |
| **src/DSCEngine.sol** | Asal engine: deposit, mint, redeem, burn, health factor, liquidation. |
| **src/libraries/OracleLib.sol** | Price feed ki staleness check — agar feed 3 ghante se purana ho to revert karta hai. |
| **test/unit/DSCEngineTest.t.sol** | Unit tests (18 tests). |
| **test/fuzz/** | Handler-based invariant tests aur OpenInvariants tests. |
| **test/mocks/** | MockV3Aggregator aur ERC20Mock (local testing ke liye). |
| **script/DeployDSC.s.sol** | Deploy script (HelperConfig se network config leta hai). |
| **script/HelperConfig.s.sol** | Network config: Sepolia par asal WETH/WBTC aur price feeds, Anvil par mocks. |

## Tests

```bash
forge test
```

- **Unit tests:** 18/18 pass (deposit, mint, health factor, liquidation, OracleLib).
- **Fuzz / invariant tests:** handler-based invariants (128,000 calls, ~42,000 deposits/mints/redeems) pass. OpenInvariants pass hue lekin un ke saare calls revert hue, is liye un ki coverage kamzor thi — ye honestly note kiya gaya hai.
- **Counter files:** `forge init` ke template files (`src/Counter.sol`, `test/Counter.t.sol`, `script/Counter.s.sol`) is assignment ka hissa nahi thay, is liye hata diye gaye hain. Is se pehle total 22 tests thay (18 unit + 2 Counter + 2 invariant), ab **20 tests** hain.

## Sepolia (live deploy)

Sepolia par deploy ho chuka hai (block 12296171), aur teeno contracts Etherscan par verified hain (compiler v0.8.38):

- DSC: `0x3BBE550229bAcbb6bE8c09ce584Ad7EE994c0B7F`
- DSCEngine: `0x1BAf0C0Eb7dadeEcF35f47bf8F3915c6549B725F`
- OracleLib: `0x0846A7F2a648a6A04Db00AF0EAc88B0aCb7E6587`

Sepolia config (HelperConfig):

- WETH/USD feed: `0x694AA1769357215DE4FAC081bf1f309aDC325306`
- WBTC/USD feed: `0x1b44F3514812d835EB1BDB0acB33d3fA3351Ee43`
- WETH: `0xdd13E55209Fd76AfE204dBda4007C227904f0a81`
- WBTC: `0x8f3Cf7ad23Cd3CaDbD9735AFf958023239c6A063`

DSC ki ownership DSCEngine ko transfer ki gayi hai (sirf engine mint/burn kar sakta hai).

## Live demo (Sepolia)

Live demo ho chuka hai (wallet `0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978`):

1. 0.1 ETH wrap karke 0.1 WETH banaya.
2. DSCEngine ko approve kiya, collateral deposit kiya.
3. **25 DSC mint kiye.**
4. Health factor: **2.957**, collateral value: **$147.86**.

## Deploy karna

```bash
forge script script/DeployDSC.s.sol --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --broadcast
```

`.env` mein ye hone chahiye (keys apni daalni hain, kabhi commit nahi karni):

```
SEPOLIA_RPC_URL=https://ethereum-sepolia-rpc.publicnode.com
CHAIN_ID=11155111
PRIVATE_KEY=
ETHERSCAN_API_KEY=
```

## Note: deployed contract vs local code

Sepolia par deployed DSCEngine mein ek chhota farq hai: local code mein health factor ka guard hai (`if (totalDscMinted == 0) return type(uint256).max;`), jo deployed version mein nahi hai. Is liye local source ko deployed contract ke against verify karne ki koshish nahi karni — bytecode match nahi karega.

## Aage kya?

Ye stablecoin **Sepolia testnet demo** hai, mainnet nahi. Gold collateral (PAXG/XAUT) baad ka kaam hai — engine collateral-agnostic hai, is liye sirf HelperConfig badalna hoga. Pakistan mein asal stablecoin ke liye PVARA licence chahiye hota hai.
