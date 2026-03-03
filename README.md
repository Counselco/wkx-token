# wKX — Wrapped ChronX on Base

**wKX** is an ERC-20 token on [Base](https://base.org) (Ethereum L2) that represents native [ChronX](https://chronx.io) KX tokens.

| Property | Value |
|----------|-------|
| **Name** | Wrapped ChronX |
| **Symbol** | wKX |
| **Decimals** | 6 (matching KX grain precision) |
| **Chain** | Base (Chain ID 8453) |
| **Standard** | ERC-20 (OpenZeppelin v5) |

## How the Bridge Works

1. **KX to wKX (Wrapping):** User deposits native KX into the bridge operator's ChronX wallet. The bridge operator mints an equivalent amount of wKX to the user's Base address.

2. **wKX to KX (Unwrapping):** User calls `burn(amount)` on the wKX contract. The bridge operator monitors `BridgeBurn` events and sends the equivalent native KX to the user's ChronX wallet.

The bridge operator (contract owner) is the only address that can mint new wKX. Anyone can burn their own wKX.

## Contract Security

- Built on [OpenZeppelin](https://openzeppelin.com) ERC20 + Ownable (battle-tested, audited code)
- Owner-only minting prevents unauthorized token creation
- No max supply cap on contract (the real cap is the 8.27B native KX supply)
- Simple, auditable contract (~40 lines of logic)

## Development

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) (forge, cast)
- ETH on Base for gas fees

### Build and Test

```bash
forge build
forge test -vv
```

### Deploy to Base Mainnet

```bash
# Set your private key (NEVER commit this!)
export DEPLOYER_PRIVATE_KEY=your_private_key_here

# Deploy
forge script script/Deploy.s.sol --rpc-url https://mainnet.base.org --broadcast --private-key $DEPLOYER_PRIVATE_KEY

# Verify on BaseScan
forge verify-contract CONTRACT_ADDRESS src/WKX.sol:WKX --chain base
```

### Mint wKX

```bash
cast send CONTRACT_ADDRESS "mint(address,uint256)" YOUR_ADDRESS AMOUNT \
  --rpc-url https://mainnet.base.org --private-key $DEPLOYER_PRIVATE_KEY
```

### Create Uniswap v3 Pool

```bash
export WKX_ADDRESS=your_deployed_wkx_address
export DEPLOYER_ADDRESS=your_metamask_address

forge script script/CreatePool.s.sol --rpc-url https://mainnet.base.org --broadcast --private-key $DEPLOYER_PRIVATE_KEY
```

## Links

- **ChronX Website:** https://chronx.io
- **ChronX GitHub:** https://github.com/Counselco/chronx
- **Base:** https://base.org
- **Uniswap v3 (Base):** https://app.uniswap.org/?chain=base
