// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title BridgeToken
/// @notice The token that moves across the custom bridge. One copy is deployed
/// on each chain. Only that chain's CustomBridge contract can mint and burn,
/// which is what keeps the total supply across both chains constant:
/// burn on the source chain, mint the same amount on the destination chain.
contract BridgeToken is ERC20, Ownable {
    /// @notice The only address allowed to mint and burn (the CustomBridge).
    address public bridge;

    /// @notice Amount minted by the testnet faucet.
    uint256 public constant FAUCET_AMOUNT = 10 ether;

    error BridgeToken__OnlyBridge();
    error BridgeToken__ZeroAddress();

    event BridgeSet(address indexed bridge);

    constructor() ERC20("Bridge Token", "BRG") Ownable(msg.sender) {}

    modifier onlyBridge() {
        if (msg.sender != bridge) revert BridgeToken__OnlyBridge();
        _;
    }

    /// @notice Point the token at its bridge contract. Owner only.
    function setBridge(address newBridge) external onlyOwner {
        if (newBridge == address(0)) revert BridgeToken__ZeroAddress();
        bridge = newBridge;
        emit BridgeSet(newBridge);
    }

    /// @notice Mint tokens. Only the bridge, when a transfer arrives.
    function mint(address to, uint256 amount) external onlyBridge {
        _mint(to, amount);
    }

    /// @notice Burn tokens. Only the bridge, when a transfer leaves.
    function burn(address from, uint256 amount) external onlyBridge {
        _burn(from, amount);
    }

    /// @notice Testnet-only faucet: anyone can claim demo tokens to bridge.
    /// This would never exist on mainnet — it is here so the bridge can be
    /// tested without buying anything, like Chainlink's CCIP-BnM drip.
    function faucet() external {
        _mint(msg.sender, FAUCET_AMOUNT);
    }
}
