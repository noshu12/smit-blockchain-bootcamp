// SPDX-License-Identifier: MIT
pragma solidity ^0.8.38;

/// @title WETH — Wrapped Ether (WETH9 style)
/// @notice ETH ko ERC-20 token mein wrap karta hai: 1 ETH = 1 WETH.
/// @dev Canonical WETH9 jaisa contract. ETH khud ERC-20 nahi hai, is liye
///     DeFi contracts (jaise stablecoin engine, marketplace, lottery) us ko
///     seedha token ki tarah use nahi kar sakte. WETH ETH ko ERC-20 ki
///     shakal de deta hai — deposit karo to WETH milta hai, withdraw karo
///     to WETH jal jata hai aur wahi ETH wapas milta hai.
contract WETH {
    string public name = "Wrapped Ether";
    string public symbol = "WETH";
    uint8 public decimals = 18;

    event Approval(address indexed src, address indexed guy, uint256 wad);
    event Transfer(address indexed src, address indexed dst, uint256 wad);
    event Deposit(address indexed dst, uint256 wad);
    event Withdrawal(address indexed src, uint256 wad);

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    uint256 public totalSupply;

    /// @notice Seedha ETH bhejne par bhi deposit ho jata hai.
    receive() external payable {
        deposit();
    }

    /// @notice Koi aur calldata ke saath ETH bheje to bhi deposit ho jata hai.
    fallback() external payable {
        deposit();
    }

    /// @notice ETH jama karo, utna hi WETH mint ho jata hai (1:1).
    function deposit() public payable {
        balanceOf[msg.sender] += msg.value;
        totalSupply += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice WETH burn karo, utna hi ETH wapas milta hai.
    /// @dev Pehle balance ghatao, phir ETH bhejo — reentrancy se mehfooz
    ///      rehne ka tareeqa (checks-effects-interactions).
    function withdraw(uint256 wad) public {
        require(balanceOf[msg.sender] >= wad, "WETH: insufficient balance");
        // forge-lint: disable-next-line(missing-events-access-control) — burn is fully logged: Withdrawal event emitted below
        balanceOf[msg.sender] -= wad;
        totalSupply -= wad;
        emit Withdrawal(msg.sender, wad);
        (bool success, ) = msg.sender.call{value: wad}("");
        require(success, "WETH: ETH transfer failed");
    }

    /// @notice Kisi aur ko apne WETH kharch karne ki ijazat do.
    function approve(address guy, uint256 wad) public returns (bool) {
        allowance[msg.sender][guy] = wad;
        emit Approval(msg.sender, guy, wad);
        return true;
    }

    /// @notice Apne WETH kisi aur ko bhejo.
    function transfer(address dst, uint256 wad) public returns (bool) {
        return transferFrom(msg.sender, dst, wad);
    }

    /// @notice `src` ke WETH `dst` ko bhejo (khud ke hon to ijazat nahi
    ///         chahiye, kisi aur ke hon to `approve` wali ijazat chahiye).
    function transferFrom(address src, address dst, uint256 wad) public returns (bool) {
        require(balanceOf[src] >= wad, "WETH: insufficient balance");

        if (src != msg.sender && allowance[src][msg.sender] != type(uint256).max) {
            require(allowance[src][msg.sender] >= wad, "WETH: insufficient allowance");
            allowance[src][msg.sender] -= wad;
        }

        balanceOf[src] -= wad;
        balanceOf[dst] += wad;
        emit Transfer(src, dst, wad);
        return true;
    }
}
