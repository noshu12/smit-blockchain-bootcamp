# 20 — Chainlink CCIP Token Bridge

Send test tokens between two chains using Chainlink's Cross-Chain
Interoperability Protocol (CCIP), and trace one transfer from its source
transaction through the CCIP message ID to the recipient's destination balance.

**Lane:** Ethereum Sepolia (source) → Avalanche Fuji (destination)
**Token:** CCIP-BnM (Chainlink's burn-and-mint test token)
**CCIP fees:** paid in LINK

## How it works

CCIP moves tokens between chains through a **router** contract on each chain.
Every chain has a **chain selector** — Chainlink's own ID for the chain. It is
not the chain ID: Sepolia's chain ID is `11155111`, but its CCIP chain
selector is `16015286601757825753`.

One transfer, step by step:

1. `TokenSender` (Sepolia) builds a CCIP message: receiver address on Fuji,
   the token and amount, and LINK as the fee token.
2. It asks the Sepolia router for the fee with `getFee`, approves the router
   to take the fee and the tokens, then calls `ccipSend`.
3. The router returns a **message ID**. The CCIP-BnM tokens are **burned** on
   Sepolia (BnM = burn and mint).
4. Chainlink's network carries the message to Fuji. This takes a few minutes.
5. On Fuji, CCIP **mints** the same amount of CCIP-BnM to `TokenReceiver`,
   then calls its `ccipReceive` function.
6. `TokenReceiver` checks the message really came from the allowlisted source
   chain and sender contract, records the message ID, token and amount, and
   emits `MessageReceived`.

The transfer can be traced end to end: source transaction on Sepolia
Etherscan → message ID on the [CCIP Explorer](https://ccip.chain.link) →
`MessageReceived` event and token balance on Fuji.

## Contracts

| Contract | Chain | Job |
| --- | --- | --- |
| `src/TokenSender.sol` | Ethereum Sepolia | Builds the CCIP message, pays the fee in LINK, sends tokens |
| `src/TokenReceiver.sol` | Avalanche Fuji | Receives tokens through CCIP, records the last message |
| `src/mocks/MockCCIPRouter.sol` | Local only | Test stand-in for the CCIP router (both chains in one) |
| `src/mocks/ERC20Mock.sol` | Local only | Mintable ERC-20 used as mock LINK / mock CCIP-BnM in tests |

### Security: allowlists on both sides

- `TokenSender` only sends to **allowlisted destination chains**
  (`allowlistDestinationChain`), and only the owner can send.
- `TokenReceiver` only accepts messages from **allowlisted source chains**
  (`allowlistSourceChain`) and **allowlisted sender contracts**
  (`allowlistSender`). Anyone can deploy a CCIP sender, so without this check
  a stranger could send tokens with a fake message.
- `ccipReceive` itself can only be called by the CCIP router — that check is
  in Chainlink's `CCIPReceiver` base contract (`onlyRouter`).

## Network addresses

From the official [CCIP Directory](https://docs.chain.link/ccip/directory/testnet):

| | Ethereum Sepolia (source) | Avalanche Fuji (destination) |
| --- | --- | --- |
| Chain ID | `11155111` | `43113` |
| Chain selector | `16015286601757825753` | `14767482510784806043` |
| CCIP router | `0x0BF3dE8c5D3e8A2B34D2BEeB17ABfCeBaf363A59` | `0xF694E193200268f9a4868e4Aa017A0118C9a8177` |
| LINK | `0x779877A7B0D9E8603169DdbD7836e478b4624789` | `0x0b9d5D9136855f6FEc3c0993feE6E9CE8a297846` |
| CCIP-BnM | `0xFd57b4ddBf88a4e07fF4e34C487b99af2Fe82a05` | `0xD21341536c5cF5EB1bcb58f6723cE26e8D8E90e4` |

## Tests

9 unit tests, all passing with zero warnings. One `MockCCIPRouter` plays both
chains locally: `ccipSend` pulls the fee and tokens from the sender, then
`deliverLastMessage` hands the tokens to the receiver and calls `ccipReceive`,
exactly like real CCIP execution.

| Test | What it proves |
| --- | --- |
| `testSendTokensPayLINK` | Sending returns a message ID; tokens + LINK fee leave the sender |
| `testRevertWhenDestinationChainNotAllowlisted` | Sending to a non-allowlisted chain reverts |
| `testRevertWhenNotEnoughLinkForFees` | Sending without LINK for the fee reverts |
| `testOnlyOwnerCanSend` | A stranger cannot send |
| `testReceiveTokensAfterDelivery` | Full flow: receiver records message ID, token, amount and holds the tokens |
| `testRevertWhenSourceChainNotAllowlisted` | Messages from a non-allowlisted source chain revert |
| `testRevertWhenSenderNotAllowlisted` | Messages from a non-allowlisted sender contract revert |
| `testWithdrawReceivedTokens` | Owner can withdraw received tokens |
| `testOnlyOwnerCanAllowlist` | A stranger cannot change the allowlists |

Run them with:

```bash
forge test
```

## Setup

Libraries (note: chainlink-brownie-contracts **1.3.0** is required — the
older 1.1.1 has no CCIP contracts):

```bash
mkdir lib
cp -r ../18-stablecoin/lib/forge-std lib/
cp -r ../18-stablecoin/lib/openzeppelin-contracts lib/
git clone --depth 1 --branch 1.3.0 https://github.com/smartcontractkit/chainlink-brownie-contracts lib/chainlink-brownie-contracts
```

`.env` (never commit this file, never share the private key):

```bash
SEPOLIA_RPC_URL=
FUJI_RPC_URL=https://api.avax-test.network/ext/bc/C/rpc
PRIVATE_KEY=
ETHERSCAN_API_KEY=
SENDER_ADDRESS=
RECEIVER_ADDRESS=
```

## Live demo: Sepolia → Fuji

You need one wallet funded on both testnets:

- **Sepolia ETH** for gas, **Sepolia LINK** for the CCIP fee
  ([Chainlink faucet](https://faucets.chain.link/sepolia))
- **Fuji AVAX** for gas ([Avalanche faucet](https://build.avax.network/console/primary-network/faucet))
- **CCIP-BnM on Sepolia**: call `drip(yourAddress)` on the CCIP-BnM contract —
  it mints 1 CCIP-BnM to your wallet.

### 1. Deploy the sender on Sepolia

```bash
source .env
forge script script/DeployTokenSender.s.sol:DeployTokenSender --rpc-url $SEPOLIA_RPC_URL --broadcast --verify --etherscan-api-key $ETHERSCAN_API_KEY -vv
```

Put the deployed address in `.env` as `SENDER_ADDRESS`, then `source .env` again.

### 2. Deploy the receiver on Fuji

```bash
forge script script/DeployTokenReceiver.s.sol:DeployTokenReceiver --rpc-url $FUJI_RPC_URL --broadcast -vv
```

Put the deployed address in `.env` as `RECEIVER_ADDRESS`, then `source .env` again.

### 3. Fund the sender contract

The sender contract pays the CCIP fee and provides the tokens, so it needs
CCIP-BnM and LINK. First drip CCIP-BnM to your wallet, then transfer
CCIP-BnM and LINK to the sender contract:

```bash
cast send 0xFd57b4ddBf88a4e07fF4e34C487b99af2Fe82a05 "drip(address)" <YOUR_WALLET_ADDRESS> --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
cast send 0xFd57b4ddBf88a4e07fF4e34C487b99af2Fe82a05 "transfer(address,uint256)" $SENDER_ADDRESS 1000000000000000000 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
cast send 0x779877A7B0D9E8603169DdbD7836e478b4624789 "transfer(address,uint256)" $SENDER_ADDRESS 2000000000000000000 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### 4. Send 0.1 CCIP-BnM to Fuji

```bash
forge script script/SendTokens.s.sol:SendTokens --rpc-url $SEPOLIA_RPC_URL --broadcast -vv --gas-estimate-multiplier 200
```

The `--gas-estimate-multiplier 200` matters: without it, the gas estimate from
simulation can be too low and the transaction runs out of gas inside the CCIP
token pool (this happened on the first live attempt — the transaction reverted
safely and no tokens moved).

The script prints the **CCIP message ID**.

### 5. Trace the transfer

1. **Source transaction** — the Sepolia tx from step 4 on
   [Sepolia Etherscan](https://sepolia.etherscan.io): `TokensTransferred`
   event with the message ID.
2. **CCIP message** — paste the message ID into the
   [CCIP Explorer](https://ccip.chain.link) and watch it go from
   *In progress* to *Success* (a few minutes).
3. **Destination balance** — on Fuji, check the receiver:
   - `getLastReceivedMessageDetails()` returns the same message ID, the Fuji
     CCIP-BnM address and `100000000000000000` (0.1 CCIP-BnM).
   - The receiver's CCIP-BnM balance on
     [Snowtrace testnet](https://testnet.snowtrace.io) shows 0.1 CCIP-BnM.

```bash
cast call $RECEIVER_ADDRESS "getLastReceivedMessageDetails()(bytes32,address,uint256)" --rpc-url $FUJI_RPC_URL
cast call 0xD21341536c5cF5EB1bcb58f6723cE26e8D8E90e4 "balanceOf(address)(uint256)" $RECEIVER_ADDRESS --rpc-url $FUJI_RPC_URL
```

## Deployment

Deployed live on 2026-12-14:

| Contract | Chain | Address |
| --- | --- | --- |
| TokenSender | Ethereum Sepolia | [`0xD45f54fcB65823e007336743610c42bedB17B91B`](https://sepolia.etherscan.io/address/0xD45f54fcB65823e007336743610c42bedB17B91B) (Etherscan-verified) |
| TokenReceiver | Avalanche Fuji | [`0x2Ab5178E89325bea2e0033e6fe40f46489F6F4a7`](https://testnet.snowtrace.io/address/0x2Ab5178E89325bea2e0033e6fe40f46489F6F4a7) |

### Live transfer trace

0.1 CCIP-BnM sent from Sepolia to Fuji on 2026-12-14:

| Step | Detail |
| --- | --- |
| Source transaction (Sepolia) | [`0x9c058b98079fac3e783a6bda6259382fe6002d1c3ff03a59366979452aed87dd`](https://sepolia.etherscan.io/tx/0x9c058b98079fac3e783a6bda6259382fe6002d1c3ff03a59366979452aed87dd) |
| CCIP message ID | `0x81f10f3e1fc9700360399f85c5cf62075f2dace292ba6e2c628910840d44f0db` ([CCIP Explorer](https://ccip.chain.link)) |
| Amount | 0.1 CCIP-BnM |
| CCIP fee | 0.0638 LINK |
| Destination transaction (Fuji) | [`0xc55bbd13da2db67646a4a411f8c6e46d0b2f7b0f5dc1ce887086c01894beec86`](https://testnet.snowtrace.io/tx/0xc55bbd13da2db67646a4a411f8c6e46d0b2f7b0f5dc1ce887086c01894beec86) — receiver holds 0.1 CCIP-BnM |
