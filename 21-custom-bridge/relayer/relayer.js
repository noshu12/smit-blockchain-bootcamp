// Authorized backend relayer for the custom cross-chain bridge.
//
// How it works:
//   1. Watches the source chain bridge for BridgeOut events (tokens burned).
//   2. For each event, checks the destination bridge has not already
//      processed that transfer ID (replay protection lives on-chain too).
//   3. Calls bridgeIn on the destination chain, which mints the matching
//      amount to the recipient.
//
// On startup it also scans past BridgeOut events from SOURCE_START_BLOCK
// (if set), so a transfer sent while the relayer was off still gets relayed.
//
// Config comes from relayer/.env — see README. The relayer wallet must be
// the address set as `relayer` in the destination CustomBridge contract,
// and it needs destination-chain gas (Fuji AVAX in our demo).

const fs = require("fs");
const path = require("path");
const { ethers } = require("ethers");

// Tiny .env loader so the only dependency is ethers.
function loadEnv() {
  const envPath = path.join(__dirname, ".env");
  if (!fs.existsSync(envPath)) return;
  for (const line of fs.readFileSync(envPath, "utf8").split("\n")) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const eq = trimmed.indexOf("=");
    if (eq === -1) continue;
    const key = trimmed.slice(0, eq).trim();
    const value = trimmed.slice(eq + 1).trim();
    if (!(key in process.env)) process.env[key] = value;
  }
}
loadEnv();

const {
  SOURCE_RPC_URL,
  DEST_RPC_URL,
  SOURCE_BRIDGE_ADDRESS,
  DEST_BRIDGE_ADDRESS,
  RELAYER_PRIVATE_KEY,
  SOURCE_START_BLOCK,
} = process.env;

for (const [name, value] of Object.entries({
  SOURCE_RPC_URL,
  DEST_RPC_URL,
  SOURCE_BRIDGE_ADDRESS,
  DEST_BRIDGE_ADDRESS,
  RELAYER_PRIVATE_KEY,
})) {
  if (!value) {
    console.error(`Missing ${name} in relayer/.env`);
    process.exit(1);
  }
}

const BRIDGE_ABI = [
  "event BridgeOut(bytes32 indexed transferId, address indexed sender, address indexed recipient, uint256 amount, uint256 destinationChainId)",
  "function bridgeIn(bytes32 transferId, address recipient, uint256 amount)",
  "function processedTransfers(bytes32 transferId) view returns (bool)",
];

// Provider with a generous request timeout; public testnet RPCs can be slow.
function makeProvider(url) {
  const request = new ethers.FetchRequest(url);
  request.timeout = 60000;
  return new ethers.JsonRpcProvider(request);
}

async function main() {
  console.log("Starting relayer...");
  const sourceProvider = makeProvider(SOURCE_RPC_URL);
  const destProvider = makeProvider(DEST_RPC_URL);
  const relayerWallet = new ethers.Wallet(RELAYER_PRIVATE_KEY, destProvider);

  const sourceBridge = new ethers.Contract(SOURCE_BRIDGE_ADDRESS, BRIDGE_ABI, sourceProvider);
  const destBridge = new ethers.Contract(DEST_BRIDGE_ADDRESS, BRIDGE_ABI, relayerWallet);

  console.log(`Relayer wallet: ${relayerWallet.address}`);
  console.log("Checking source chain connection...");
  const sourceNetwork = await sourceProvider.getNetwork();
  console.log(`Source chain ${sourceNetwork.chainId} bridge: ${SOURCE_BRIDGE_ADDRESS}`);
  console.log("Checking destination chain connection...");
  const destNetwork = await destProvider.getNetwork();
  console.log(`Dest   chain ${destNetwork.chainId} bridge: ${DEST_BRIDGE_ADDRESS}`);

  // Relay one BridgeOut event. Safe to call twice for the same transfer:
  // the destination contract rejects an already-processed transfer ID.
  async function relay(transferId, recipient, amount) {
    console.log(`Checking if ${transferId} was already processed...`);
    const alreadyProcessed = await destBridge.processedTransfers(transferId);
    if (alreadyProcessed) {
      console.log(`Skip ${transferId} — already processed on destination`);
      return;
    }
    console.log(`Relaying ${transferId}: ${ethers.formatEther(amount)} BRG -> ${recipient}`);
    const tx = await destBridge.bridgeIn(transferId, recipient, amount);
    console.log(`  bridgeIn tx sent: ${tx.hash}`);
    await tx.wait();
    console.log(`  Done. Minted on destination chain.`);
  }

  // 1. Catch up on transfers sent while the relayer was offline.
  //    A failure here must not stop the listener below from starting.
  if (SOURCE_START_BLOCK) {
    const fromBlock = Number(SOURCE_START_BLOCK);
    console.log(`Scanning past BridgeOut events from block ${fromBlock}...`);
    try {
      const pastEvents = await sourceBridge.queryFilter(
        sourceBridge.filters.BridgeOut(),
        fromBlock,
        "latest"
      );
      console.log(`Found ${pastEvents.length} past transfer(s)`);
      for (const event of pastEvents) {
        const { transferId, recipient, amount } = event.args;
        try {
          await relay(transferId, recipient, amount);
        } catch (err) {
          console.error(`Failed to relay ${transferId}:`, err.code || "", err.message);
        }
      }
    } catch (err) {
      console.error("Past-event scan failed:", err.code || "", err.message);
    }
  }

  // 2. Listen for new transfers.
  console.log("Listening for new BridgeOut events... (Ctrl+C to stop)");
  sourceBridge.on("BridgeOut", async (transferId, sender, recipient, amount, destinationChainId) => {
    try {
      console.log(`BridgeOut seen: ${transferId} from ${sender} to chain ${destinationChainId}`);
      await relay(transferId, recipient, amount);
    } catch (err) {
      console.error(`Failed to relay ${transferId}:`, err.code || "", err.message);
    }
  });
}

main().catch((err) => {
  console.error("Relayer failed to start:", err.code || "", err.message);
  process.exit(1);
});
