# ⛓️ SMIT Blockchain Bootcamp — Noushad Alam

![Solidity](https://img.shields.io/badge/Solidity-0.8.28-363636?logo=solidity)
![Foundry](https://img.shields.io/badge/Foundry-1.10.1-DC382D?logo=foundry)
![Network](https://img.shields.io/badge/Network-Sepolia-627EEA?logo=ethereum)
![Tests](https://img.shields.io/badge/Foundry_Tests-32%2F32-brightgreen)
![Status](https://img.shields.io/badge/Assignments-14%2F17_Done-brightgreen)

> **17 assignments. 5 phases. 1 journey — from writing my first contract to upgradeable proxies, gasless payments, and my own stablecoin.**
> Everything here is **deployed and verified live on Sepolia testnet** — not just code on a laptop.

- 👤 **Author:** Noushad Alam ([@noshu12](https://github.com/noshu12))
- 🌐 **Network:** Sepolia testnet (chainId `11155111`)
- 👛 **Deployer:** `0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978` (Account 1)
- 🔗 **Explorer:** [Sepolia Etherscan](https://sepolia.etherscan.io)

---

## 🗺️ The journey — how the 17 topics connect

```mermaid
flowchart TB
    subgraph P1["Phase 1 — Foundation"]
        A["1. Blockchain<br/>Fundamentals"] --> B["2. Solidity<br/>Programming"]
        B --> C["3. Fund Me"]
    end
    subgraph P2["Phase 2 — Money & Tokens"]
        D["4. ERC20 + ERC721"] --> E["5. Foundry"]
        E --> F["6. Lottery<br/>Chainlink VRF"]
    end
    subgraph P3["Phase 3 — Trust & Signatures"]
        G["7. Multisig<br/>Wallet"] --> H["8. EIP-191"]
        H --> I["9. EIP-712"]
        I --> J["10. EIP-3009"]
    end
    subgraph P4["Phase 4 — Advanced Patterns"]
        K["11. call()"] --> L["12. delegatecall()"]
        L --> M["13. UUPS Proxy"]
    end
    subgraph P5["Phase 5 — Real Money"]
        N["14. Wrapped<br/>Ethereum"] --> O["15. Stablecoin<br/>(DSC)"]
        O -.-> P["16-17. Custom<br/>Stable Coin + CCIP<br/>(pending)"]
    end
    C --> D
    F --> G
    J --> K
    M --> N
```

> **The story in one line:** first I learned to *write* a contract → then to *move money and tokens* with it → then to *trust* it without trusting people (signatures) → then to *upgrade* it without breaking it → then to *build my own dollar* (stablecoin).

---

## 📊 By the numbers

| Metric | Value |
|---|---|
| Assignments complete | **14 / 17** ✅ (3 pending: Custom Stable Coin, Chainlink CCIP, Custom CCIP) |
| Contracts live on Sepolia | **8+** |
| Foundry tests passing (`my-project` full suite) | **32 / 32** ✅ |
| Multisig EIP-712 tests | **6 / 6** ✅ |
| Delegatecall tests | **3 / 3** ✅ |
| UUPS tests | **3 / 3** ✅ |
| DSCEngine tests | **18 / 18** ✅ (+ fuzz / invariant) |
| EIP-191 signature tests | **2 / 2** ✅ |
| VRF subscription | **12606** (LINK 47.25, checked 2026-11-29) |
| Live draws completed | ETH Raffle ✅ · USDC Raffle (single-player) ✅ |

---

## 📚 All 17 assignments — what I built + live proof

| # | Topic | What I built | Live proof (Sepolia) |
|---|---|---|---|
| 1 | **Blockchain Fundamentals** | Notes: blocks, consensus, why data can't change | `01-fundamentals/` |
| 2 | **Solidity Programming** | Storage, factory pattern, AddFive | `02-solidity/` |
| 3 | **Fund Me** | Contract accepts ETH, Chainlink price feed enforces $5 minimum | Feed `0x694A…306` |
| 4 | **ERC20 + ERC721** | NALAM token + NFT marketplace — **5 NALAM = 1 NFT** | Token `0x3793…15d6` · NFT `0x344c…8E4A` · Market `0xAD23…c73` |
| 5 | **Foundry** | Full toolchain: `forge test`, scripts, Anvil, cast | `forge test` 32/32 ✅ |
| 6 | **Lottery (VRF v2)** | ETH + USDC raffles, Chainlink VRF picks a verifiable random winner | ETH Raffle `0x4E7c…6976` (OPEN) · USDC Raffle `0xa84A…4F07` (OPEN) |
| 7 | **Multisig Wallet** | 2-of-3 owners must approve — one person can't move funds alone | Remix token test ✅ · EIP-712 version 6/6 ✅ |
| 8 | **EIP-191** | Signed messages with the `\x19Ethereum Signed Message` prefix | `EIP191Signature.sol` · test 2/2 ✅ |
| 9 | **EIP-712** | Typed structured-data signing (domain separator) | EIP-712 Multisig 6/6 ✅ |
| 10 | **EIP-3009** | **Gasless payment:** signer signs off-chain, relayer submits + pays gas | Tx `0x50ab…1902` (block 12210820) |
| 11 | **call()** | Low-level calls — `(success, data)`, manual `require(success)` | Receiver `0xD1af…60a0` · Demo `0xff25…600` — 4/4 ✅ |
| 12 | **delegatecall()** | Logic's code, caller's storage — the heart of proxies | Logic `0x6Bbf…1Df9` · Proxy `0x3554…8D8D` — 3/3 ✅ |
| 13 | **UUPS Proxy** | Upgradeable contract — same address + data, new logic (42 → 43) | Proxy `0x435B…4Fee` · upgrade block 12230469 · increment block 12230470 |
| 14 | **Wrapped Ethereum** | Wrapped 0.1 Sepolia ETH into WETH to use as stablecoin collateral | Tx `0x7d26…037e` (block 12302352) |
| 15 | **Stablecoins (DSC)** | My own DAI-style stablecoin: 200% overcollateralized, health factor, liquidation | DSC `0x3BBE…0B7F` · Engine `0x1BAf…725F` · verified ✅ · live demo: 0.1 WETH → 25 DSC |
| 16 | **Custom Stable Coin (UUPS)** | ⏳ Pending — my own name + collateral, upgradeable via UUPS | — |
| 17 | **Chainlink CCIP** | ⏳ Pending — cross-chain messaging (incl. Custom CCIP), not started | — |

---

## 🔑 The three systems that show the whole story

### 1️⃣ EIP-3009 — payment without gas (Item 10)

```mermaid
sequenceDiagram
    participant A1 as Signer (A1)
    participant A2 as Relayer (A2)
    participant USDC as Sepolia USDC
    participant A3 as Receiver (A3)
    A1->>A1: Sign EIP-712 authorization<br/>(off-chain, 0 gas, no approve)
    A1->>A2: Send signature
    A2->>USDC: transferWithAuthorization<br/>(relayer pays gas)
    USDC->>A3: 10 USDC received
```

**Result:** A1 paid **zero gas**, no approve — A2 submitted, A3 got 10 USDC. Tx `0x50ab58e7607df619d1c400a08d6adeb7060d2027fab778ac9c4dad08ce911902`.

### 2️⃣ UUPS Proxy — upgrade without losing data (Item 13)

```mermaid
flowchart LR
    U["👤 User"] --> P["ERC1967Proxy<br/>0x435B...4Fee<br/>address + data NEVER change"]
    P -->|"delegatecall"| V1["BoxV1<br/>number = 42"]
    P -.->|"upgradeToAndCall<br/>(owner only)"| V2["BoxV2<br/>number = 42 → increment → 43"]
```

**Result:** proxy address stayed the same, `number` stayed **42** after upgrade, then V2's new `increment()` made it **43**. Only the owner can upgrade (`_authorizeUpgrade` + `onlyOwner`).

### 3️⃣ NFT Marketplace — 5 tokens = 1 NFT (Item 4)

```mermaid
flowchart LR
    T["🪙 NALAM Token<br/>ERC20"] -->|"5 NALAM"| M["TokenToNFT<br/>0xAD23...c73"]
    M -->|"mints"| N["🖼️ NFT<br/>ERC721"]
```

---

## 🗂️ Repo map

```
smit-blockchain-bootcamp/
├── README.md                          ← you are here
├── .gitignore                         ← .env / node_modules / lib never pushed
├── 01-fundamentals/                   ← notes
├── 02-solidity/                       ← SimpleStorage, StorageFactory, AddFive
├── 03-fund-me/                        ← FundMe.sol + PriceConverter.sol
├── 04-erc20-erc721/                   ← NoushadAlam.sol (ERC20 v2)
│   └── nft-marketplace/               ← Token, NFT, TokenToNFT, Factory
├── 05-foundry-lottery-multisig/       ← my-project: Raffle, RaffleUSDC, Multisig, EIP-191
├── 06-eip3009/                        ← transferWithAuthorization.js
├── 07-call/                           ← CallDemo.sol + callDemo.js
├── 08-delegatecall/                   ← Foundry project + delegateCallDemo.js
├── 09-uups/                           ← Foundry project + uupsDemo.js
└── 10-stablecoin/                      ← DSC stablecoin: DSCEngine, OracleLib, tests
```

---

## ▶️ How to run

**Foundry projects** (`05-foundry-lottery-multisig`, `08-delegatecall`, `09-uups`, `10-stablecoin`):

```bash
forge install   # Chainlink / OpenZeppelin deps (lib/ is not in the repo)
forge test      # all tests
```

**Node.js demos** (`06-eip3009`, `07-call`, `08-delegatecall`, `09-uups`):

```bash
npm install
# put SIGNER_PRIVATE_KEY in .env (never commit it)
node script/<demo>.js
```

---

## ⚠️ Honest pending list

These are **not hidden** — they are still open:

- Custom Stable Coin (UUPS) — own name + collateral, not started
- Chainlink CCIP + Custom CCIP — cross-chain messaging, not started
- NFT buy flow on Sepolia — needs a mint first (A2 balance was 0)
- Multisig Sepolia deploy — Foundry version tested, deploy pending
- USDC 4-player redraw — needs LINK top-up (47.25 LINK in sub 12606, target ~50+)
- Old contracts stuck (do NOT reuse): ETH Raffle `0x3D17…6B38` (0.01 ETH) · USDC Raffle `0x2131…7C9` (40 USDC, callback gas was too low — fixed to 300,000 in the new one)

---

## 🚀 What's next

1. **Raffle dApp** — a real product on Sepolia: tickets in NALAM/USDC, VRF draw, NFT prize, multisig treasury, UUPS upgradeable, gasless entry via EIP-3009
2. **RWA Gold token** — tokenized gold (PAXG-style): mint/burn, multisig vault, Chainlink XAU/USD price feed
3. **x402 agentic payments** — the EIP-3009 core I already built, with an HTTP layer around it, so AI agents can pay per API request

---

## 🔧 Reference

- **Sepolia RPC:** `https://ethereum-sepolia-rpc.publicnode.com` (backup: `https://rpc.sepolia.ethpandaops.io`)
- **Sepolia USDC:** `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` (6 decimals) — EIP-712 domain name **"USDC"**, version **"2"**
- **VRF:** subscription `12606` · Coordinator `0x8103B0A8A00be2DDC778e6e7eaa21791Cd364625`
- **Faucets:** [Chainlink](https://faucets.chain.link/sepolia) (LINK) · [Circle](https://faucet.circle.com) (USDC)
