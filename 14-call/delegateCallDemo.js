// delegatecall() demo — JavaScript version (Sepolia)
// Deploys Logic + Proxy, then:
// Step 1 — Proxy.setNumberViaDelegatecall(42): Proxy.number() = 42, Logic.number() = 0
// Step 2 — Proxy.setNumberViaCall(99): Proxy.number() = 42 (unchanged), Logic.number() = 99
// Run: node delegateCallDemo.js

require('dotenv').config();

const { ethers } = require('ethers');

const RPC_URL = 'https://ethereum-sepolia-rpc.publicnode.com';

const LOGIC_ABI = [{"inputs":[],"name":"number","outputs":[{"internalType":"uint256","name":"","type":"uint256"}],"stateMutability":"view","type":"function"},{"inputs":[{"internalType":"uint256","name":"_number","type":"uint256"}],"name":"setNumber","outputs":[],"stateMutability":"nonpayable","type":"function"}];
const LOGIC_BYTECODE = '0x6080604052348015600e575f5ffd5b506101268061001c5f395ff3fe6080604052348015600e575f5ffd5b50600436106030575f3560e01c80633fb5c1cb1460345780638381f58a14604c575b5f5ffd5b604a60048036038101906046919060a6565b6066565b005b6052606f565b604051605d919060d9565b60405180910390f35b805f8190555050565b5f5481565b5f5ffd5b5f819050919050565b6088816078565b81146091575f5ffd5b50565b5f8135905060a0816081565b92915050565b5f6020828403121560b85760b76074565b5b5f60c3848285016094565b91505092915050565b60d3816078565b82525050565b5f60208201905060ea5f83018460cc565b9291505056fea2646970667358221220499d6e58f63ec7b0f9055c64dd35f73349a1c989450f9b99956d1282eddb6bf164736f6c634300081c0033';
const PROXY_ABI = [{"inputs":[{"internalType":"address","name":"_implementation","type":"address"}],"stateMutability":"nonpayable","type":"constructor"},{"inputs":[],"name":"implementation","outputs":[{"internalType":"address","name":"","type":"address"}],"stateMutability":"view","type":"function"},{"inputs":[],"name":"number","outputs":[{"internalType":"uint256","name":"","type":"uint256"}],"stateMutability":"view","type":"function"},{"inputs":[{"internalType":"uint256","name":"_number","type":"uint256"}],"name":"setNumberViaCall","outputs":[],"stateMutability":"nonpayable","type":"function"},{"inputs":[{"internalType":"uint256","name":"_number","type":"uint256"}],"name":"setNumberViaDelegatecall","outputs":[],"stateMutability":"nonpayable","type":"function"}];
const PROXY_BYTECODE = '0x608060405234801561000f575f5ffd5b5060405161070c38038061070c833981810160405281019061003191906100d5565b8060015f6101000a81548173ffffffffffffffffffffffffffffffffffffffff021916908373ffffffffffffffffffffffffffffffffffffffff16021790555050610100565b5f5ffd5b5f73ffffffffffffffffffffffffffffffffffffffff82169050919050565b5f6100a48261007b565b9050919050565b6100b48161009a565b81146100be575f5ffd5b50565b5f815190506100cf816100ab565b92915050565b5f602082840312156100ea576100e9610077565b5b5f6100f7848285016100c1565b91505092915050565b6105ff8061010d5f395ff3fe608060405234801561000f575f5ffd5b506004361061004a575f3560e01c80632af012241461004e5780635c60da1b1461006a5780638381f58a14610088578063b842ba67146100a6575b5f5ffd5b610068600480360381019061006391906103d6565b6100c2565b005b61007261021b565b60405161007f9190610440565b60405180910390f35b610090610240565b60405161009d9190610468565b60405180910390f35b6100c060048036038101906100bb91906103d6565b610245565b005b5f60015f9054906101000a900473ffffffffffffffffffffffffffffffffffffffff1673ffffffffffffffffffffffffffffffffffffffff168260405160240161010c9190610468565b6040516020818303038152906040527f3fb5c1cb000000000000000000000000000000000000000000000000000000007bffffffffffffffffffffffffffffffffffffffffffffffffffffffff19166020820180517bffffffffffffffffffffffffffffffffffffffffffffffffffffffff838183161783525050505060405161019691906104d3565b5f60405180830381855af49150503d805f81146101ce576040519150601f19603f3d011682016040523d82523d5f602084013e6101d3565b606091505b5050905080610217576040517f08c379a000000000000000000000000000000000000000000000000000000000815260040161020e90610543565b60405180910390fd5b5050565b60015f9054906101000a900473ffffffffffffffffffffffffffffffffffffffff1681565b5f5481565b5f60015f9054906101000a900473ffffffffffffffffffffffffffffffffffffffff1673ffffffffffffffffffffffffffffffffffffffff168260405160240161028f9190610468565b6040516020818303038152906040527f3fb5c1cb000000000000000000000000000000000000000000000000000000007bffffffffffffffffffffffffffffffffffffffffffffffffffffffff19166020820180517bffffffffffffffffffffffffffffffffffffffffffffffffffffffff838183161783525050505060405161031991906104d3565b5f604051808303815f865af19150503d805f8114610352576040519150601f19603f3d011682016040523d82523d5f602084013e610357565b606091505b505090508061039b576040517f08c379a0000000000000000000000000000000000000000000000000000000008152600401610392906105ab565b60405180910390fd5b5050565b5f5ffd5b5f819050919050565b6103b5816103a3565b81146103bf575f5ffd5b50565b5f813590506103d0816103ac565b92915050565b5f602082840312156103eb576103ea61039f565b5b5f6103f8848285016103c2565b91505092915050565b5f73ffffffffffffffffffffffffffffffffffffffff82169050919050565b5f61042a82610401565b9050919050565b61043a81610420565b82525050565b5f6020820190506104535f830184610431565b92915050565b610462816103a3565b82525050565b5f60208201905061047b5f830184610459565b92915050565b5f81519050919050565b5f81905092915050565b8281835e5f83830152505050565b5f6104ad82610481565b6104b7818561048b565b93506104c7818560208601610495565b80840191505092915050565b5f6104de82846104a3565b915081905092915050565b5f82825260208201905092915050565b7f64656c656761746563616c6c206661696c6564000000000000000000000000005f82015250565b5f61052d6013836104e9565b9150610538826104f9565b602082019050919050565b5f6020820190508181035f83015261055a81610521565b9050919050565b7f63616c6c206661696c65640000000000000000000000000000000000000000005f82015250565b5f610595600b836104e9565b91506105a082610561565b602082019050919050565b5f6020820190508181035f8301526105c281610589565b905091905056fea2646970667358221220e75fb00f66ffbc7e42113f1e37e9f79ff613b826a7d9fc96549bac989da8db3264736f6c634300081c0033';

async function main() {
  const provider = new ethers.JsonRpcProvider(RPC_URL);
  const signer = new ethers.Wallet(process.env.SIGNER_PRIVATE_KEY, provider);
  console.log('Deployer:', signer.address);

  const LogicFactory = new ethers.ContractFactory(LOGIC_ABI, LOGIC_BYTECODE, signer);
  const logic = await LogicFactory.deploy();
  await logic.waitForDeployment();
  const logicAddr = await logic.getAddress();
  console.log('Logic deployed to:', logicAddr);

  const ProxyFactory = new ethers.ContractFactory(PROXY_ABI, PROXY_BYTECODE, signer);
  const proxy = await ProxyFactory.deploy(logicAddr);
  await proxy.waitForDeployment();
  const proxyAddr = await proxy.getAddress();
  console.log('Proxy deployed to:', proxyAddr);

  // Step 1 — delegatecall: Logic ka code, Proxy ka storage
  console.log('\nStep 1 — Proxy.setNumberViaDelegatecall(42)');
  const tx1 = await proxy.setNumberViaDelegatecall(42);
  console.log('Tx hash:', tx1.hash);
  await tx1.wait();
  console.log('Proxy.number() =', await proxy.number()); // expect 42
  console.log('Logic.number() =', await logic.number()); // expect 0

  // Step 2 — call: Logic ka code, Logic ka storage
  console.log('\nStep 2 — Proxy.setNumberViaCall(99)');
  const tx2 = await proxy.setNumberViaCall(99);
  console.log('Tx hash:', tx2.hash);
  await tx2.wait();
  console.log('Proxy.number() =', await proxy.number()); // expect 42 (unchanged)
  console.log('Logic.number() =', await logic.number()); // expect 99
}

main().catch((err) => {
  console.error('Error:', err.reason || err.message || err);
  process.exit(1);
});
