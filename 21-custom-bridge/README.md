# 21 — Custom Cross-Chain Bridge (Without Chainlink)

Build a testnet bridge without Chainlink: burn tokens on the source chain,
have an authorized backend relay the confirmed transfer, and mint the
matching amount on the destination chain. Track transfer IDs so each
transfer is processed once.

**Lane:** Ethereum Sepolia (source) → Avalanche Fuji (destination)
**Token:** BRG (Bridge Token) — one copy deployed on each chain
**Relayer:** a Node.js backend (`relayer/relayer.js`) run by the bridge owner

## How it works

Assignment 20 used Chainlink CCIP, where a decentralized network verifies
and carries the message. This assignment builds the same idea by hand, so
every piece CCIP hid is now visible:

1. **Burn on source.** The user calls `bridgeOut(destinationChainId,
   recipient, amount)` on Sepolia. Their BRG is **burned** and a `BridgeOut`
   event is emitted with a unique **transfer ID**:
   `keccak256(sourceChainId, bridgeAddress, nonce)`.
2. **Relay.** The authorized backend watches Sepolia for `BridgeOut`
   events. When one is confirmed, it reads the transfer ID, recipient and
   amount from the event.
3. **Mint on destination.** The backend calls `bridgeIn(transferId,
   recipient, amount)` on Fuji. The bridge checks the caller really is the
   authorized relayer, checks this transfer ID was **never processed
   before**, marks it processed, and **mints** the matching amount.

Supply stays constant across both chains: every mint on Fuji is matched by
an earlier burn on Sepolia.

### The honest trade-off: trust

In CCIP, no single party can fake a message — a committee of nodes must
agree. Here, **one authorized relayer is trusted**: if the relayer key is
compromised, the attacker could call `bridgeIn` with invented transfer IDs
and mint unbacked tokens. The on-chain checks (only-relayer, processed-once)
limit accidents and replays, but they cannot remove trust in the relayer.
That is exactly the problem decentralized bridges like CCIP exist to solve.

## Contracts

| Contract | Chain | Job |
| --- | --- | --- |
| `src/BridgeToken.sol` | Both | BRG token; only the bridge can mint/burn; testnet faucet for demo tokens |
| `src/CustomBridge.sol` | Both | `bridgeOut` burns + emits event; `bridgeIn` mints once per transfer ID |
| `relayer/relayer.js` | Backend | Watches `BridgeOut` on source, calls `bridgeIn` on destination |

### Security checks

- **Replay protection:** `processedTransfers[transferId]` is set before
  minting; the same transfer ID can never mint twice.
- **Only the relayer** can call `bridgeIn` (`relayer` set by the owner).
- **Destination allowlist:** `bridgeOut` only sends to allowlisted chains.
- **Only the bridge** can mint or burn BRG — users cannot mint for
  themselves (except the small testnet faucet, which exists only so the
  demo can be tested, like Chainlink's CCIP-BnM drip).

## Tests

11 unit tests, all passing with zero warnings. Two token+bridge pairs
simulate the two chains, and the test plays the relayer between them.

| Test | What it proves |
| --- | --- |
| `testBridgeOutBurnsTokensAndEmitsEvent` | Tokens burn, supply drops, event carries the transfer ID |
| `testBridgeOutRevertsWhenDestinationNotAllowlisted` | Sending to a non-allowlisted chain reverts |
| `testBridgeOutRevertsOnZeroAmount` | Zero-amount sends revert |
| `testBridgeOutRevertsOnZeroRecipient` | Zero-address recipient reverts |
| `testBridgeInMintsMatchingAmount` | Relayer mints the matching amount, ID marked processed |
| `testBridgeInRevertsOnReplay` | The same transfer ID can never mint twice |
| `testBridgeInRevertsWhenNotRelayer` | A stranger cannot mint through the bridge |
| `testFullBridgeRoundTrip` | Burn on source + mint on destination; total supply unchanged |
| `testOnlyOwnerCanSetRelayerAndAllowlist` | Only the owner controls relayer and allowlist |
| `testOnlyBridgeCanMintAndBurn` | Only the bridge contract can mint/burn BRG |
| `testFaucetMintsDemoTokens` | Faucet gives demo tokens for testing |

Run them with:

```bash
forge test
```

The relayer was also tested end to end locally against two Anvil chains
(chain IDs 11155111 and 43113): deploy on both, start the relayer, bridge
out 1 BRG, and the destination balance becomes 1 BRG automatically.

## Setup

Libraries (forge-std + OpenZeppelin only — no Chainlink in this one):

```bash
mkdir lib
cp -r ../20-ccip-token-bridge/lib/forge-std lib/
cp -r ../20-ccip-token-bridge/lib/openzeppelin-contracts lib/
```

`.env` in the project root (never commit this file, never share the key):

```bash
SEPOLIA_RPC_URL=
FUJI_RPC_URL=https://api.avax-test.network/ext/bc/C/rpc
PRIVATE_KEY=
ETHERSCAN_API_KEY=
BRIDGE_ADDRESS=
```

Relayer dependencies:

```bash
cd relayer
npm install
```

## Live demo: Sepolia → Fuji

You need one wallet funded on both testnets: Sepolia ETH for gas and Fuji
AVAX for gas (the relayer pays Fuji gas when it mints). The same wallet is
owner and authorized relayer on both chains.

### 1. Deploy on Sepolia

```bash
source .env
forge script script/DeployBridge.s.sol:DeployBridge --rpc-url $SEPOLIA_RPC_URL --broadcast --verify --etherscan-api-key $ETHERSCAN_API_KEY -vv
```

Note the `BridgeToken` and `CustomBridge` addresses. The script wires the
token to the bridge and allowlists Fuji (43113) as the destination.

### 2. Deploy on Fuji

```bash
forge script script/DeployBridge.s.sol:DeployBridge --rpc-url $FUJI_RPC_URL --broadcast -vv
```

Same wiring, with Sepolia (11155111) allowlisted, so tokens can also come
back.

### 3. Configure and start the relayer

Create `relayer/.env`:

```bash
SOURCE_RPC_URL=<your Sepolia RPC URL>
DEST_RPC_URL=https://api.avax-test.network/ext/bc/C/rpc
SOURCE_BRIDGE_ADDRESS=<Sepolia CustomBridge address>
DEST_BRIDGE_ADDRESS=<Fuji CustomBridge address>
RELAYER_PRIVATE_KEY=<relayer wallet private key>
SOURCE_START_BLOCK=<optional: scan past BridgeOut events from this block>
```

Then start it (leave it running in its own terminal):

```bash
cd relayer
npm start
```

### 4. Bridge 1 BRG from Sepolia

In another terminal, put the Sepolia bridge address in the root `.env` as
`BRIDGE_ADDRESS`, then:

```bash
source .env
forge script script/BridgeOut.s.sol:BridgeOut --rpc-url $SEPOLIA_RPC_URL --broadcast -vv
```

The script claims faucet tokens if needed, burns 1 BRG, and prints the
**transfer ID**. Within seconds the relayer terminal shows the event being
relayed and the `bridgeIn` transaction on Fuji.

### 5. Verify on Fuji

```bash
cast call <FUJI_TOKEN_ADDRESS> "balanceOf(address)(uint256)" <YOUR_WALLET_ADDRESS> --rpc-url $FUJI_RPC_URL
cast call <FUJI_BRIDGE_ADDRESS> "processedTransfers(bytes32)(bool)" <TRANSFER_ID> --rpc-url $FUJI_RPC_URL
```

Balance shows `1000000000000000000` (1 BRG) and the transfer ID reads
`true` — processed exactly once. Calling `bridgeIn` again with the same ID
reverts with `CustomBridge__TransferAlreadyProcessed`.

## Deployment

Deployed live on 2026-12-14:

| Contract | Chain | Address |
| --- | --- | --- |
| BridgeToken | Ethereum Sepolia | [`0x1626207622e119B8FEc2F29ED029AD6aD70F6AD2`](https://sepolia.etherscan.io/address/0x1626207622e119B8FEc2F29ED029AD6aD70F6AD2) |
| CustomBridge | Ethereum Sepolia | [`0xb76c20080F63aEF1EE0264bA4035BCa2f274F209`](https://sepolia.etherscan.io/address/0xb76c20080F63aEF1EE0264bA4035BCa2f274F209) |
| BridgeToken | Avalanche Fuji | [`0xef8d72467AF14638ecec17228b332B99b3Ad1175`](https://testnet.snowtrace.io/address/0xef8d72467AF14638ecec17228b332B99b3Ad1175) |
| CustomBridge | Avalanche Fuji | [`0xcA3576129f818c27Fbd7FEF4845E5eef99894F34`](https://testnet.snowtrace.io/address/0xcA3576129f818c27Fbd7FEF4845E5eef99894F34) |

### Live transfer

1 BRG bridged from Sepolia to Fuji on 2026-12-14 through the relayer
backend:

| Step | Detail |
| --- | --- |
| Source transaction (Sepolia, burn) | [`0xfbb67a22863b2d97fab4d31ce0e8fece3275875354aafa6f5abf3629bdcfea34`](https://sepolia.etherscan.io/tx/0xfbb67a22863b2d97fab4d31ce0e8fece3275875354aafa6f5abf3629bdcfea34) |
| Transfer ID | `0x88db80d4d9c82f47e575b6a186b714d59b0d8c0c0f2bd8a5760e48809cdc9fdd` |
| Destination transaction (Fuji, mint) | [`0x203628893ca40e01430921bd9117b1bc8bb3b8e248c48c3864feed8cfab86d83`](https://testnet.snowtrace.io/tx/0x203628893ca40e01430921bd9117b1bc8bb3b8e248c48c3864feed8cfab86d83) |
| Result | Sepolia balance 10 → 9 BRG, Fuji balance 0 → 1 BRG, `processedTransfers(transferId) = true` |
