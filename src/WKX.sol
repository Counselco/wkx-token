// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Wrapped ChronX (wKX)
/// @notice ERC-20 representation of native KX on Base L2.
///         The owner (bridge operator) mints wKX when native KX is deposited,
///         and anyone can burn their wKX to request native KX back.
/// @dev Decimals = 6, matching KX grain precision (1 KX = 1,000,000 grains).
contract WKX is ERC20, Ownable {
    /// @notice Emitted when wKX is minted (native KX deposited into bridge).
    event BridgeMint(address indexed to, uint256 amount);

    /// @notice Emitted when wKX is burned (user requests native KX withdrawal).
    event BridgeBurn(address indexed from, uint256 amount);

    constructor(address initialOwner)
        ERC20("Wrapped ChronX", "wKX")
        Ownable(initialOwner)
    {}

    /// @notice Returns 6 decimals (matching native KX grain precision).
    function decimals() public pure override returns (uint8) {
        return 6;
    }

    /// @notice Mint wKX to an address. Only callable by the owner (bridge operator).
    /// @param to    Recipient address.
    /// @param amount Raw amount (with 6 decimal places, so 1 wKX = 1_000_000).
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
        emit BridgeMint(to, amount);
    }

    /// @notice Burn your own wKX to request native KX back via the bridge.
    /// @param amount Raw amount to burn.
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
        emit BridgeBurn(msg.sender, amount);
    }
}
