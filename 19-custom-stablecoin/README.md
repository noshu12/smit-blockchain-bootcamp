# Assignment 19 — Custom Stablecoin: $1 Mint Fee + UUPS Upgrade (V1 → V2)

> **PDF requirement:** Build a collateral-backed stablecoin that charges a flat **$1 per successful mint** and sends the fee to the **treasury**. For the UUPS version, deploy **V1 with fee-free minting** and open a borrower position. **Upgrade the engine to V2** to introduce the fee. Verify that the **proxy address, collateral, and debt are preserved** and that the **next mint sends $1 to the treasury**.

## Kya banaya hai

Ye assignment 18-stablecoin (DSC) ka agla step hai — wahi collateral-backed stablecoin, lekin is baar **engine UUPS upgradeable hai** aur **V2 mein mint fee** hai.

| Cheez | Detail |
|---|---|
| Token | `CustomStablecoin` (CSC), 1 CSC = $1 |
| Collateral | Sirf WETH (18 mein WETH + WBTC thay, yahan sirf WETH — fee aur upgrade par focus hai) |
| Engine V1 | Fee-free minting, UUPS proxy ke peeche |
| Engine V2 | Flat **$1 (1 CSC)** mint fee, treasury ko jati hai |
| Overcollateralization | 200% (liquidation threshold 50%) |
| Health factor | >= 1 hona chahiye, warna mint/redeem revert |
| Liquidation | Threshold 50%, bonus 10% |
| Price feed | Chainlink ETH/USD (mock Anvil par, asli Sepolia par) |
| Tests | **9/9 pass, zero warnings** |

## Fee kaise kaam karti hai (V2)

User jitna mint karta hai, us mein se **$1 treasury ko** aur **baaqi user ko** milta hai. User ka **debt poora amount** hota hai — kyun ke us ne utna hi CSC nikaala hai, fee sirf mint karne ki keemat hai.

```
User mints 50 CSC (V2):
  → User ko milta hai:  49 CSC
  → Treasury ko milta hai: 1 CSC ($1 fee)
  → User ka debt: 50 CSC (poora amount)
  → Total supply barhti hai: 50 CSC
```

V1 mein aisa kuch nahi hota — user ko poora amount milta hai, treasury ko 0.

```solidity
// V2 ka mintCsc — fee logic
uint256 public constant MINT_FEE = 1e18; // $1 = 1 CSC

function mintCsc(uint256 amountCscToMint) public nonReentrant moreThanZero(amountCscToMint) {
    if (amountCscToMint <= MINT_FEE) {
        revert StablecoinEngineV2__MintAmountTooSmall(); // 1 CSC ya kam mint nahi ho sakta
    }
    s_cscMinted[msg.sender] += amountCscToMint; // debt POORA amount
    _revertIfHealthFactorIsBroken(msg.sender);
    uint256 userAmount = amountCscToMint - MINT_FEE;
    s_csc.mint(msg.sender, userAmount); // user ko (amount - $1)
    s_csc.mint(s_treasury, MINT_FEE);   // treasury ko $1
    emit MintFeePaid(msg.sender, s_treasury, MINT_FEE);
}
```

## UUPS upgrade kaise safe hai

Upgrade ke baad **proxy address, collateral aur debt** mehfooz rehte hain — is ki 3 wajah hain:

1. **Proxy address kabhi nahi badalta.** `ERC1967Proxy` ek dafa deploy hota hai. Upgrade sirf proxy ke peeche wala implementation contract badalta hai (`upgradeToAndCall`).
2. **Storage layout V1 aur V2 mein EXACTLY same hai.** Dono files mein state variables isi order mein hain: `s_priceFeeds`, `s_collateralDeposited`, `s_cscMinted`, `s_collateralTokens`, `s_csc`, `s_treasury`. V2 mein koi variable na hataaya gaya, na pehle daala gaya — sirf naya **constant** `MINT_FEE` aaya hai, aur constant storage mein jagah nahi leta.
3. **Treasury ka slot V1 mein hi reserve hai.** V1 ki `initialize()` treasury address set karti hai lekin use nahi karti. V2 wahi slot parhta hai — is liye upgrade ke baad treasury wahi rehta hai jo deploy waqt tha.

```
V1 storage layout          V2 storage layout
─────────────────          ─────────────────
s_priceFeeds               s_priceFeeds        (same slot)
s_collateralDeposited      s_collateralDeposited
s_cscMinted                s_cscMinted
s_collateralTokens         s_collateralTokens
s_csc                      s_csc
s_treasury                 s_treasury
                           MINT_FEE = 1e18     (constant — storage nahi)
```

**Token upgrade nahi hota.** `CustomStablecoin` (CSC) ka owner proxy hai. Proxy ke peeche V1 ho ya V2, owner hamesha proxy address hi rehta hai — is liye mint/burn ka haq hamesha engine ke paas rehta hai.

**Upgrade sirf owner kar sakta hai** (`_authorizeUpgrade` mein `onlyOwner`).

## Files

```
19-custom-stablecoin/
├── src/
│   ├── CustomStablecoin.sol       # CSC token (ERC20, mint/burn sirf owner = proxy)
│   ├── StablecoinEngineV1.sol     # UUPS engine V1 — fee-free minting
│   ├── StablecoinEngineV2.sol     # UUPS engine V2 — $1 mint fee to treasury
│   └── libraries/
│       └── OracleLib.sol          # Chainlink price staleness check (3-hour timeout)
├── test/
│   ├── mocks/
│   │   ├── MockV3Aggregator.sol   # Chainlink feed ka mock (ETH = $2000)
│   │   └── ERC20Mock.sol          # Anvil par WETH ki jagah
│   └── unit/
│       └── StablecoinEngineUUPS.t.sol  # 9 tests — poora V1 → upgrade → V2 flow
├── script/
│   ├── HelperConfig.s.sol         # Sepolia feeds / Anvil mocks (sirf WETH)
│   ├── DeployStablecoinEngine.s.sol  # STEP 1: CSC + V1 + Proxy deploy
│   └── UpgradeToV2.s.sol          # STEP 2: V2 deploy + upgradeToAndCall
├── foundry.toml                   # solc 0.8.38, optimizer 200
├── remappings.txt                 # OZ, OZ-upgradeable, Chainlink, forge-std
├── .gitignore                     # cache/, out/, lib/, broadcast/, .env
└── .env                           # RPC, keys, addresses (git mein nahi jata)
```

## Tests — 9/9 pass

| # | Test | Kya check karta hai |
|---|---|---|
| 1 | `testV1MintIsFeeFree` | V1 mein 100 CSC mint — user ko 100, treasury ko 0 |
| 2 | `testBorrowerPositionOpened` | Position khuli: 10 WETH collateral, 100 CSC debt, HF > 1 |
| 3 | `testUpgradePreservesProxyAddressCollateralAndDebt` | Upgrade ke baad proxy address, collateral, debt — teeno same |
| 4 | `testV2MintSendsOneDollarFeeToTreasury` | V2 mein 50 CSC mint — user ko 49, treasury ko 1, debt 150 |
| 5 | `testV2MintAtOrBelowFeeReverts` | 1 CSC ya 0.5 CSC mint revert (fee se chhota) |
| 6 | `testNonOwnerCannotUpgrade` | Stranger upgrade nahi kar sakta |
| 7 | `testHealthFactorEnforcedAfterUpgrade` | Upgrade ke baad bhi zyada mint revert (HF rule) |
| 8 | `testBurnAndRedeemStillWorksAfterUpgrade` | Upgrade ke baad burn 50 + redeem 1 WETH kaam karta hai |
| 9 | `testV2FeeIsExactlyOneDollarAndAccumulates` | Fee exactly 1e18, 2 mints = treasury ko 2 CSC |

Test mein price mock hai: ETH = $2000. 10 WETH = $20,000 collateral. 100 CSC debt par health factor = (20000 × 50%) / 100 = **100**.

```bash
forge test
```

## Deploy — Sepolia (2 steps)

### Step 1: V1 deploy karo

```bash
source .env
forge script script/DeployStablecoinEngine.s.sol:DeployStablecoinEngine \
  --rpc-url $SEPOLIA_RPC_URL --broadcast --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY -vvvv
```

Is se milega: CSC token address, V1 implementation address, **Proxy address**. Proxy address ko `.env` mein `PROXY_ADDRESS` mein likho.

### Step 2: Borrower position kholo (V1 par, fee-free)

```bash
# 1. WETH wrap karo (Sepolia WETH: 0xdd13E55209Fd76AfE204dBda4007C227904f0a81)
cast send 0xdd13E55209Fd76AfE204dBda4007C227904f0a81 "deposit()" \
  --value 10ether --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY

# 2. Proxy ko WETH approve karo
cast send 0xdd13E55209Fd76AfE204dBda4007C227904f0a81 \
  "approve(address,uint256)" $PROXY_ADDRESS 10000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY

# 3. 10 WETH deposit + 100 CSC mint (V1 — fee FREE, user ko poora 100 milega)
cast send $PROXY_ADDRESS \
  "depositCollateralAndMintCsc(address,uint256,uint256)" \
  0xdd13E55209Fd76AfE204dBda4007C227904f0a81 10000000000000000000 100000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### Step 3: V2 mein upgrade karo

```bash
forge script script/UpgradeToV2.s.sol:UpgradeToV2 \
  --rpc-url $SEPOLIA_RPC_URL --broadcast --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY -vvvv
```

### Step 4: Verify karo (PDF ki requirement)

```bash
# Proxy address wahi hai?
cast call $PROXY_ADDRESS "getTreasury()" --rpc-url $SEPOLIA_RPC_URL

# Collateral abhi bhi 10 WETH hai?
cast call $PROXY_ADDRESS "getCollateralBalanceOfUser(address,address)" \
  $WALLET_ADDRESS 0xdd13E55209Fd76AfE204dBda4007C227904f0a81 \
  --rpc-url $SEPOLIA_RPC_URL

# Debt abhi bhi 100 CSC hai?
cast call $PROXY_ADDRESS "getAccountInformation(address)" $WALLET_ADDRESS \
  --rpc-url $SEPOLIA_RPC_URL

# Agla mint: 50 CSC mint karo — user ko 49, treasury ko 1 milega
cast send $PROXY_ADDRESS "mintCsc(uint256)" 50000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY

# Treasury balance check karo (CSC token address se)
cast call $CSC_ADDRESS "balanceOf(address)" $TREASURY_ADDRESS \
  --rpc-url $SEPOLIA_RPC_URL
# → 1000000000000000000 (1 CSC = $1 fee)
#
# NOTE: Treasury deploy waqt deployer (A1) hoti hai. Agar A1 khud mint kare
# to fee usi wallet mein aati hai — user ko 49 + treasury ko 1 = kul 50 CSC
# usi wallet mein dikhenge. Fee ko alag se dekhne ke liye mint wali transaction
# ki receipt mein `MintFeePaid` event dekho, ya doosri wallet se mint karo.
```

## Sepolia deploy

| Contract | Address |
|---|---|
| CustomStablecoin (CSC) | _deploy ke baad likhna_ |
| StablecoinEngineV1 (implementation) | _deploy ke baad likhna_ |
| ERC1967Proxy (engine — hamesha yahi address use hota hai) | _deploy ke baad likhna_ |
| StablecoinEngineV2 (implementation) | _deploy ke baad likhna_ |
| Treasury | _deployer address (A1)_ |

## 18-stablecoin se farq

| Cheez | 18-stablecoin | 19-custom-stablecoin |
|---|---|---|
| Engine | Non-upgradeable `DSCEngine` | UUPS upgradeable `StablecoinEngineV1` → `V2` |
| Collateral | WETH + WBTC | Sirf WETH |
| Mint fee | Koi nahi | V2 mein flat $1 per mint → treasury |
| Token | DSC | CSC (`CustomStablecoin`) |
| Deploy | Ek step | Do steps (V1 deploy, phir V2 upgrade) |

## Notes

- `forge-lint` warnings zero hain — har disable ke saath wajah likhi hai.
- `initialize()` dobara nahi chalti — proxy pehle se initialized hai, is liye V2 ki `initialize()` sirf interface ke liye hai, upgrade mein use nahi hoti.
- Mint amount hamesha fee ($1) se bara hona chahiye, warna `MintAmountTooSmall` revert.
- Treasury deploy waqt `msg.sender` (deployer) hoti hai — Sepolia par A1.
