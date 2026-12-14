# ⛓️ SMIT Blockchain Bootcamp — Noushad Alam

![Solidity](https://img.shields.io/badge/Solidity-0.8.38-363636?logo=solidity)
![Foundry](https://img.shields.io/badge/Foundry-1.10.1-DC382D?logo=foundry)
![Network](https://img.shields.io/badge/Network-Sepolia-627EEA?logo=ethereum)
![Tests](https://img.shields.io/badge/Foundry_Tests-152%2F152-brightgreen)
![Status](https://img.shields.io/badge/Assignments-21%2F21_Done-brightgreen)

> **21 assignments. 5 phases. 1 journey — from writing my first contract to upgradeable proxies, gasless payments, my own stablecoin, and cross-chain bridges.**
> Everything here is **deployed and verified live on Sepolia testnet** — not just code on a laptop.

- 👤 **Author:** Noushad Alam ([@noshu12](https://github.com/noshu12))
- 🌐 **Network:** Sepolia testnet (chainId `11155111`)
- 👛 **Deployer:** `0x702df27cC93579f6d57c8a4dF6a6C1e872e1F978` (Account 1)
- 🔗 **Explorer:** [Sepolia Etherscan](https://sepolia.etherscan.io)

---

## 🗺️ The journey — how the 21 topics connect

```mermaid
flowchart TB
    subgraph P1["Phase 1 — Foundation"]
        A["1. Blockchain<br/>Fundamentals"] --> B["2. Solidity<br/>Programming"]
        B --> C["3. Fund Me"]
    end
    subgraph P2["Phase 2 — Money & Tokens"]
        D["4. ERC20 Token"] --> E["5. ERC721 NFT"]
        E --> F["6. NFT<br/>Marketplace"]
        F --> G["7. Factory"]
        G --> H["8. Foundry"]
        H --> I["9. Lottery<br/>Chainlink VRF"]
    end
    subgraph P3["Phase 3 — Trust & Signatures"]
        J["10. Multisig<br/>Wallet"] --> K["11. EIP-191"]
        K --> L["12. EIP-712"]
        L --> M["13. EIP-3009"]
    end
    subgraph P4["Phase 4 — Advanced Patterns"]
        N["14. call()"] --> O["15. delegatecall()"]
        O --> P["16. UUPS Proxy"]
    end
    subgraph P5["Phase 5 — Real Money"]
        Q["17. Wrapped<br/>Ethereum"] --> R["18. Stablecoin<br/>(DSC)"]
        R --> S["19. Custom<br/>Stable Coin ✅"]
        S --> T["20. Chainlink<br/>CCIP ✅"]
        T --> U["21. Custom<br/>Bridge ✅"]
    end
    C --> D
    I --> J
    M --> N
    P --> Q
```

> **The story in one line:** first I learned to *write* a contract → then to *move money and tokens* with it → then to *trust* it without trusting people (signatures) → then to *upgrade* it without breaking it → then to *build my own dollar* (stablecoin).

---

## 📊 By the numbers

| Metric | Value |
|---|---|
| Assignments complete | **21 / 21** ✅ — all done |
| Foundry tests passing (all folders) | **152 / 152** ✅, zero warnings |
| Contracts live on Sepolia | **20+** |
| VRF subscription (v2.5) | `69302885100753804966886006595739262673777226965305508980688619780963339770438`, funded 60 LINK |
| Live draws completed | ETH Raffle ✅ · USDC Raffle (single-player) ✅ |

**Tests per folder:** 02-solidity 5/5 · 03-fund-me 8/8 · 04-erc20-token 5/5 · 05-erc721-nft 4/4 · 06-nft-marketplace 4/4 · 07-factory 3/3 · 08-foundry 5/5 · 09-lottery 30/30 · 10-foundry-lottery-multisig 6/6 · 11-eip191 2/2 · 12-eip712 5/5 · 13-eip3009 6/6 · 14-call 4/4 · 15-delegatecall 4/4 · 16-uups 3/3 · 17-weth 9/9 · 18-stablecoin 20/20 (18 unit + 2 invariant, 128,000 fuzz calls) · 19-custom-stablecoin 9/9 · 20-ccip-token-bridge 9/9 · 21-custom-bridge 11/11.

---

## 📚 All 21 assignments — what I built + live proof

| # | Topic | What I built | Live proof (Sepolia) |
|---|---|---|---|
| 1 | **Blockchain Fundamentals** | Notes: distributed ledger, hash-linked blocks, consensus, why history can't change | `01-fundamentals/` |
| 2 | **Solidity Programming** | Storage, factory pattern, AddFive | `02-solidity/` · 5/5 ✅ |
| 3 | **Fund Me** | Contract accepts ETH, Chainlink price feed enforces $5 minimum | Feed `0x694A…306` · 8/8 ✅ |
| 4 | **ERC-20 Token** | NALAM fungible token — transfer, approve, transferFrom | Token `0x3793…15d6` · 5/5 ✅ |
| 5 | **ERC-721 NFT** | Two NFTs with distinct token IDs, ownerOf check | NFT `0x344c…8E4A` · 4/4 ✅ |
| 6 | **NFT Marketplace** | **5 NALAM = 1 NFT** — approve, pay, mint | Market `0xAD23…c73` · 4/4 ✅ |
| 7 | **Factory Contract** | Deploys token + NFT + marketplace in one transaction | `07-factory/` · 3/3 ✅ |
| 8 | **Foundry** | Full toolchain: `forge test`, scripts, Anvil, cast | `08-foundry/` · 5/5 ✅ |
| 9 | **Lottery (VRF v2.5)** | ETH + USDC raffles, Chainlink VRF v2.5 picks a verifiable random winner | Raffle `0x5183…1Ba2` · RaffleUSDC `0xd643…328` · 30/30 ✅ |
| 10 | **Multisig Wallet** | 2-of-3 owners must approve — one person can't move funds alone | Wallet `0xB30C…22a9` · 6/6 ✅ |
| 11 | **EIP-191** | Signed messages with the `\x19Ethereum Signed Message` prefix | `11-eip191/` · 2/2 ✅ |
| 12 | **EIP-712** | Typed structured-data signing (domain separator), payment message verify on-chain | `12-eip712/` · 5/5 ✅ |
| 13 | **EIP-3009** | **Gasless payment:** signer signs off-chain, relayer submits + pays gas | Tx `0x50ab…1902` · 6/6 ✅ |
| 14 | **call()** | Low-level calls — `(success, data)`, manual `require(success)` | Receiver `0xD1af…60a0` · Demo `0xff25…600` · 4/4 ✅ |
| 15 | **delegatecall()** | Logic's code, caller's storage — the heart of proxies, plus `msg.sender` comparison | Logic `0x6Bbf…1Df9` · Proxy `0x3554…8D8D` · 4/4 ✅ |
| 16 | **UUPS Proxy** | Upgradeable contract — same address + data, new logic (42 → 43) | Proxy `0x435B…4Fee` · 3/3 ✅ |
| 17 | **Wrapped Ethereum** | My own WETH9-style wrapper: 1 ETH → 1 WETH, burn WETH → same ETH back, partial unwrap | WETH `0xB62a…12c1` · tx `0xd1b7…e8e2` (block 12323197) · 9/9 ✅ |
| 18 | **Stablecoins (DSC)** | My own DAI-style stablecoin: 200% overcollateralized, health factor, liquidation | DSC `0x3BBE…0B7F` · Engine `0x1BAf…725F` · verified ✅ · live demo: 0.1 WETH → 25 DSC, health factor 2.957 · 20/20 ✅ |
| 19 | **Custom Stable Coin (UUPS)** | UUPS engine V1 fee-free → V2 flat **$1 mint fee to treasury** — proxy, collateral, debt all preserved | CSC `0xCd04…1e4` · Proxy `0x966d…fc5` · V2 `0x7044…DBB` · verified ✅ · live demo: 0.1 WETH → 25 CSC (V1 free), upgrade, mint 10 → user 9 + treasury 1, debt 35, HF 2.857 · 9/9 ✅ |
| 20 | **Chainlink CCIP** | CCIP token bridge: 0.1 CCIP-BnM Sepolia → Avalanche Fuji, fee in LINK, allowlists both sides, traced via message ID | Sender `0xD45f…91B` (Sepolia, verified) · Receiver `0x2Ab5…F4a7` (Fuji) · message `0x81f1…f0db` · 9/9 ✅ |
| 21 | **Custom Cross-Chain Bridge** | Bridge without Chainlink: burn on Sepolia, authorized Node.js relayer backend, mint on Fuji, transfer IDs processed once (replay-proof) | Bridge `0xb76c…F209` (Sepolia, verified) · Bridge `0xcA35…4F34` (Fuji) · live: 1 BRG Sepolia → Fuji · 11/11 ✅ |

---

## 🔑 The three systems that show the whole story

### 1️⃣ EIP-3009 — payment without gas (Item 13)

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

### 2️⃣ UUPS Proxy — upgrade without losing data (Item 16)

```mermaid
flowchart LR
    U["👤 User"] --> P["ERC1967Proxy<br/>0x435B...4Fee<br/>address + data NEVER change"]
    P -->|"delegatecall"| V1["BoxV1<br/>number = 42"]
    P -.->|"upgradeToAndCall<br/>(owner only)"| V2["BoxV2<br/>number = 42 → increment → 43"]
```

**Result:** proxy address stayed the same, `number` stayed **42** after upgrade, then V2's new `increment()` made it **43**. Only the owner can upgrade (`_authorizeUpgrade` + `onlyOwner`).

### 3️⃣ NFT Marketplace — 5 tokens = 1 NFT (Item 6)

```mermaid
flowchart LR
    T["🪙 NALAM Token<br/>ERC20"] -->|"5 NALAM"| M["TokenToNFT<br/>0xAD23...c73"]
    M -->|"mints"| N["🖼️ NFT<br/>ERC721"]
```

NFT ownership is with the marketplace, so `buyNFT()` can mint. Live `buyNFT` test on Sepolia still pending (needs a mint first — buyer balance was 0).

---

## 🗂️ Repo map

```
smit-blockchain-bootcamp/
├── README.md                          ← you are here
├── .gitignore                         ← .env / node_modules / lib never pushed
├── 01-fundamentals/                   ← notes
├── 02-solidity/                       ← SimpleStorage, StorageFactory, AddFive
├── 03-fund-me/                        ← FundMe.sol + PriceConverter.sol
├── 04-erc20-token/                    ← NALAM ERC-20 token
├── 05-erc721-nft/                     ← NoushadNFT ERC-721
├── 06-nft-marketplace/                ← TokenToNFT: 5 NALAM = 1 NFT
├── 07-factory/                        ← ProjectFactory
├── 08-foundry/                        ← Counter demo, forge/cast/anvil
├── 09-lottery/                        ← Raffle + RaffleUSDC, VRF v2.5
├── 10-foundry-lottery-multisig/       ← MultiSigWalletEIP712 (2-of-3)
├── 11-eip191/                         ← EIP191Signature
├── 12-eip712/                         ← EIP712Payment
├── 13-eip3009/                        ← MockEIP3009Token + Sepolia USDC demo
├── 14-call/                           ← CallDemo + CallReceiver
├── 15-delegatecall/                   ← Logic + Proxy, msg.sender demo
├── 16-uups/                           ← BoxV1 / BoxV2 behind ERC1967 proxy
├── 17-weth/                           ← WETH9-style wrapper
├── 18-stablecoin/                     ← DSC stablecoin: DSCEngine, OracleLib, tests
├── 19-custom-stablecoin/              ← CSC stablecoin: UUPS V1 → V2, $1 mint fee to treasury
├── 20-ccip-token-bridge/              ← Chainlink CCIP: Sepolia → Fuji token bridge
└── 21-custom-bridge/                  ← Custom bridge: burn, relayer backend, mint
```

Every folder is its own Foundry project (except `01-fundamentals`, notes only) with its own `foundry.toml`, `remappings.txt`, `.gitignore`, `README.md` and `.env`. One serial, 01–21, no duplicate numbers, each folder holds only its own assignment's work.

---

## ▶️ How to run

**Foundry projects** (every folder from `02-solidity` to `21-custom-bridge`):

```bash
cd <folder>
forge test          # all tests in that folder, zero warnings expected
forge test -vv      # with logs
```

Libraries live in each folder's `lib/` (copied locally, gitignored — never committed). Each folder has its own `.env` with its Sepolia addresses; `SIGNER_PRIVATE_KEY` stays local and is never committed.

**Sepolia deploy** (example — WETH):

```bash
cd 17-weth
source .env
forge script script/DeployWETH.s.sol --rpc-url $SEPOLIA_RPC_URL --private-key $SIGNER_PRIVATE_KEY --broadcast
```

**Node.js demos** (`13-eip3009`, `14-call`, `15-delegatecall`, `16-uups`):

```bash
npm install
# put SIGNER_PRIVATE_KEY in .env (never commit it)
node script/<demo>.js
```

---

## ⚠️ Honest pending list

These are **not hidden** — they are still open:

- EIP-712 Sepolia deploy — contract + tests done, on-chain deploy pending
- NFT buy flow on Sepolia — needs a mint first (buyer balance was 0)
- USDC 4-player redraw — old v2 contract stuck CALCULATING with 40 USDC locked (callback gas was too low — fixed to 300,000 in the v2.5 one); no recovery
- Lottery uses manual `performUpkeep`, not Chainlink Automation (Automation registration is deprecated) — to be explained honestly to Sir
- Old contracts stuck (do NOT reuse): ETH Raffle `0x3D17…6B38` (0.01 ETH) · old v2 Raffle `0x4E7c…6976` · old v2 RaffleUSDC `0xa84A…4F07`

---

## 🚀 What's next

1. **Raffle dApp** — a real product on Sepolia: tickets in NALAM/USDC, VRF draw, NFT prize, multisig treasury, UUPS upgradeable, gasless entry via EIP-3009
2. **RWA Gold token** — tokenized gold (PAXG-style): mint/burn, multisig vault, Chainlink XAU/USD price feed
3. **x402 agentic payments** — the EIP-3009 core I already built, with an HTTP layer around it, so AI agents can pay per API request

---

## 🔧 Reference

- **Sepolia RPC:** `https://ethereum-sepolia-rpc.publicnode.com` (backup: `https://rpc.sepolia.ethpandaops.io`)
- **Sepolia USDC:** `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` (6 decimals) — EIP-712 domain name **"USDC"**, version **"2"**
- **VRF v2.5:** subscription `69302885100753804966886006595739262673777226965305508980688619780963339770438` · Coordinator `0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B` · key hash `0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae` · callback gas limit 300,000
- **Faucets:** [Chainlink](https://faucets.chain.link/sepolia) (LINK) · [Circle](https://faucet.circle.com) (USDC)
