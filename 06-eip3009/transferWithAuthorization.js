// EIP-3009: USDC transfer through signature (transferWithAuthorization)
// Relayer fee from the SAME 10 USDC: receiver gets 9, relayer gets 1.
// One EIP-3009 authorization has a single recipient, so the 10 USDC split
// needs TWO authorizations signed off-chain by the signer:
//   1) 9 USDC, signer -> receiver
//   2) 1 USDC, signer -> relayer (fee)
// Signer pays 10 USDC total. Relayer submits both and pays gas.
// Sepolia USDC: 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238
// Run: node transferWithAuthorization.js

require("dotenv").config();

const { ethers } = require("ethers");

const RPC_URL = "https://ethereum-sepolia-rpc.publicnode.com";
const USDC = "0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238";
const CHAIN_ID = 11155111;

const USDC_ABI = [
  "function balanceOf(address account) view returns (uint256)",
  "function transferWithAuthorization(address from, address to, uint256 value, uint256 validAfter, uint256 validBefore, bytes32 nonce, bytes signature) returns (bool)",
  "function authorizationState(address authorizer, bytes32 nonce) view returns (bool)",
];

async function main() {
  const signerKey = process.env.SIGNER_PRIVATE_KEY;
  const relayerKey = process.env.RELAYER_PRIVATE_KEY;
  const to = process.env.RECEIVER;
  const amount = process.env.AMOUNT || "10";
  const fee = process.env.FEE || "1";

  if (!signerKey || !relayerKey || !to) {
    console.log("Env vars missing. Set these first:");
    console.log("  SIGNER_PRIVATE_KEY=0x...   (USDC holder, signs only)");
    console.log("  RELAYER_PRIVATE_KEY=0x...  (submits tx, pays gas, earns the fee)");
    console.log("  RECEIVER=0x...             (who gets the USDC)");
    console.log("  AMOUNT=10                  (optional, default 10 USDC total)");
    console.log("  FEE=1                      (optional, default 1 USDC to relayer)");
    process.exit(1);
  }

  const provider = new ethers.JsonRpcProvider(RPC_URL);
  const signer = new ethers.Wallet(signerKey, provider);
  const relayer = new ethers.Wallet(relayerKey, provider);
  const usdc = new ethers.Contract(USDC, USDC_ABI, provider);
  const usdcAsRelayer = usdc.connect(relayer);

  const totalValue = ethers.parseUnits(amount, 6);
  const feeValue = ethers.parseUnits(fee, 6);
  const receiverValue = totalValue - feeValue; // 9 USDC to receiver
  if (feeValue >= totalValue) {
    console.log("FEE must be less than AMOUNT.");
    process.exit(1);
  }
  const validAfter = 0;
  const validBefore = Math.floor(Date.now() / 1000) + 3600; // valid for 1 hour

  const domain = {
    name: "USDC",
    version: "2",
    chainId: CHAIN_ID,
    verifyingContract: USDC,
  };
  const types = {
    TransferWithAuthorization: [
      { name: "from", type: "address" },
      { name: "to", type: "address" },
      { name: "value", type: "uint256" },
      { name: "validAfter", type: "uint256" },
      { name: "validBefore", type: "uint256" },
      { name: "nonce", type: "bytes32" },
    ],
  };

  console.log("From (signer):", signer.address);
  console.log("To (receiver):", to);
  console.log("Total:", amount, "USDC =", ethers.formatUnits(receiverValue, 6), "to receiver +", fee, "fee to relayer");
  console.log("Relayer (pays gas):", relayer.address);

  const beforeFrom = await usdc.balanceOf(signer.address);
  const beforeTo = await usdc.balanceOf(to);
  const beforeRelayer = await usdc.balanceOf(relayer.address);
  console.log("Balance before — from:", ethers.formatUnits(beforeFrom, 6), "| to:", ethers.formatUnits(beforeTo, 6), "| relayer:", ethers.formatUnits(beforeRelayer, 6), "USDC");

  // 1. Receiver share: 9 USDC, signer -> receiver (off-chain signature, no gas, no approve)
  const nonce1 = ethers.hexlify(ethers.randomBytes(32));
  const sig1 = await signer.signTypedData(domain, types, { from: signer.address, to, value: receiverValue, validAfter, validBefore, nonce: nonce1 });
  console.log("Signature 1 (receiver share):", sig1);

  const tx1 = await usdcAsRelayer.transferWithAuthorization(signer.address, to, receiverValue, validAfter, validBefore, nonce1, sig1);
  console.log("Tx 1 hash:", tx1.hash);
  const receipt1 = await tx1.wait();
  console.log("Tx 1 status:", receipt1.status === 1 ? "SUCCESS" : "FAILED", "| Block:", receipt1.blockNumber);

  // 2. Relayer fee: 1 USDC, signer -> relayer (second authorization, also signed off-chain)
  const nonce2 = ethers.hexlify(ethers.randomBytes(32));
  const sig2 = await signer.signTypedData(domain, types, { from: signer.address, to: relayer.address, value: feeValue, validAfter, validBefore, nonce: nonce2 });
  console.log("Signature 2 (fee):", sig2);

  const tx2 = await usdcAsRelayer.transferWithAuthorization(signer.address, relayer.address, feeValue, validAfter, validBefore, nonce2, sig2);
  console.log("Tx 2 hash:", tx2.hash);
  const receipt2 = await tx2.wait();
  console.log("Tx 2 status:", receipt2.status === 1 ? "SUCCESS" : "FAILED", "| Block:", receipt2.blockNumber);

  const afterFrom = await usdc.balanceOf(signer.address);
  const afterTo = await usdc.balanceOf(to);
  const afterRelayer = await usdc.balanceOf(relayer.address);
  console.log("Balance after — from:", ethers.formatUnits(afterFrom, 6), "| to:", ethers.formatUnits(afterTo, 6), "| relayer:", ethers.formatUnits(afterRelayer, 6), "USDC");
}

main().catch((err) => {
  console.error("Error:", err.reason || err.message || err);
  process.exit(1);
});
