// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";

// Minimal interfaces for Uniswap v3 interaction
interface IUniswapV3Factory {
    function createPool(address tokenA, address tokenB, uint24 fee) external returns (address pool);
    function getPool(address tokenA, address tokenB, uint24 fee) external view returns (address pool);
}

interface IUniswapV3Pool {
    function initialize(uint160 sqrtPriceX96) external;
    function slot0() external view returns (
        uint160 sqrtPriceX96, int24 tick, uint16 observationIndex,
        uint16 observationCardinality, uint16 observationCardinalityNext,
        uint8 feeProtocol, bool unlocked
    );
}

interface INonfungiblePositionManager {
    struct MintParams {
        address token0;
        address token1;
        uint24 fee;
        int24 tickLower;
        int24 tickUpper;
        uint256 amount0Desired;
        uint256 amount1Desired;
        uint256 amount0Min;
        uint256 amount1Min;
        address recipient;
        uint256 deadline;
    }

    function mint(MintParams calldata params) external payable returns (
        uint256 tokenId, uint128 liquidity, uint256 amount0, uint256 amount1
    );
}

interface IERC20 {
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function decimals() external view returns (uint8);
}

/// @notice Creates a wKX/USDC pool on Uniswap v3 on Base and adds initial liquidity.
///
///   Pool parameters:
///     - Fee tier: 1% (10000) — appropriate for low-liquidity / new tokens
///     - Price:    $0.00030 per wKX (initial, matching pre-ICO)
///     - Range:    $0.00025 – $0.00035 (concentrated liquidity)
///     - Seed:     ~$50 USDC + ~166,667 wKX
///
///   Required env vars:
///     DEPLOYER_PRIVATE_KEY  — MetaMask private key (owner of wKX contract)
///     WKX_ADDRESS           — Deployed wKX contract address
///     DEPLOYER_ADDRESS      — Your MetaMask wallet address
contract CreatePoolScript is Script {
    // ── Base Mainnet addresses ────────────────────────────
    address constant USDC            = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant UNI_FACTORY     = 0x33128a8fC17869897dcE68Ed026d694621f6FDfD;
    address constant UNI_NPM         = 0x03a520b32C04BF3bEEf7BEb72E919cf822Ed34f1;

    // ── Pool config ──────────────────────────────────────
    uint24  constant FEE_TIER = 10000;     // 1% fee tier
    // Tick spacing for 1% fee tier is 200

    function run() external {
        uint256 deployerKey = vm.envUint("DEPLOYER_PRIVATE_KEY");
        address wkxAddr     = vm.envAddress("WKX_ADDRESS");
        address deployer    = vm.envAddress("DEPLOYER_ADDRESS");

        console.log("=== Uniswap v3 Pool Creation ===");
        console.log("wKX address:", wkxAddr);
        console.log("USDC address:", USDC);
        console.log("Deployer:", deployer);

        // Determine token0/token1 ordering (Uniswap requires token0 < token1)
        address token0;
        address token1;
        bool wkxIsToken0;
        if (wkxAddr < USDC) {
            token0 = wkxAddr;
            token1 = USDC;
            wkxIsToken0 = true;
        } else {
            token0 = USDC;
            token1 = wkxAddr;
            wkxIsToken0 = false;
        }
        console.log("token0:", token0);
        console.log("token1:", token1);
        console.log("wKX is token0:", wkxIsToken0);

        // Calculate sqrtPriceX96 for $0.00030 per wKX
        // Price = USDC per wKX = 0.00030 USDC per wKX
        // Both have 6 decimals, so raw price = 0.00030 (no decimal adjustment needed)
        //
        // Uniswap price is expressed as: price = token1/token0
        // sqrtPriceX96 = sqrt(price) * 2^96
        //
        // If wKX is token0: price = USDC/wKX = 0.00030
        //   sqrtPriceX96 = sqrt(0.00030) * 2^96 = 0.01732... * 79228162514264337593543950336
        //   = 1,372,238,957,096,866,...
        //
        // If USDC is token0: price = wKX/USDC = 1/0.00030 = 3333.33...
        //   sqrtPriceX96 = sqrt(3333.33) * 2^96 = 57.735... * 79228162514264337593543950336
        //   = 4,575,446,...e18

        uint160 sqrtPriceX96;
        if (wkxIsToken0) {
            // sqrt(0.00030) * 2^96
            sqrtPriceX96 = 1_372_238_957_096_867_174_400;
        } else {
            // sqrt(3333.333...) * 2^96
            sqrtPriceX96 = 4_575_446_523_652_890_752_000_000_000;
        }

        // Calculate tick range for $0.00025 – $0.00035
        // For 1% fee tier, tick spacing = 200
        // tick = log(price) / log(1.0001)
        //
        // If wKX is token0:
        //   lower price $0.00025: tick = ln(0.00025)/ln(1.0001) = -82,906 → round to -83,000
        //   upper price $0.00035: tick = ln(0.00035)/ln(1.0001) = -79,534 → round to -79,600
        //
        // If USDC is token0:
        //   lower price means higher tick (inverse): $0.00035 → 1/0.00035=2857 → tick ~79,534 → 79,400
        //   upper price means lower tick:           $0.00025 → 1/0.00025=4000 → tick ~82,906 → 83,000

        int24 tickLower;
        int24 tickUpper;
        if (wkxIsToken0) {
            tickLower = -83000;  // ~$0.000247 (just below $0.00025)
            tickUpper = -79600;  // ~$0.000355 (just above $0.00035)
        } else {
            tickLower = 79400;   // ~$0.000352
            tickUpper = 83000;   // ~$0.000247
        }

        // Amounts: ~166,667 wKX and ~$50 USDC
        uint256 wkxAmount  = 166_667 * 1e6;  // 166,667 wKX (6 decimals)
        uint256 usdcAmount = 50 * 1e6;       // $50 USDC (6 decimals)

        vm.startBroadcast(deployerKey);

        // 1. Approve NonfungiblePositionManager to spend tokens
        IERC20(wkxAddr).approve(UNI_NPM, wkxAmount);
        IERC20(USDC).approve(UNI_NPM, usdcAmount);
        console.log("Approved NPM to spend wKX and USDC");

        // 2. Create pool (if it doesn't exist)
        IUniswapV3Factory factory = IUniswapV3Factory(UNI_FACTORY);
        address pool = factory.getPool(token0, token1, FEE_TIER);
        if (pool == address(0)) {
            pool = factory.createPool(token0, token1, FEE_TIER);
            console.log("Pool created at:", pool);

            // 3. Initialize pool with starting price
            IUniswapV3Pool(pool).initialize(sqrtPriceX96);
            console.log("Pool initialized with sqrtPriceX96:", uint256(sqrtPriceX96));
        } else {
            console.log("Pool already exists at:", pool);
        }

        // 4. Add liquidity
        uint256 amount0Desired;
        uint256 amount1Desired;
        if (wkxIsToken0) {
            amount0Desired = wkxAmount;
            amount1Desired = usdcAmount;
        } else {
            amount0Desired = usdcAmount;
            amount1Desired = wkxAmount;
        }

        INonfungiblePositionManager.MintParams memory params = INonfungiblePositionManager.MintParams({
            token0: token0,
            token1: token1,
            fee: FEE_TIER,
            tickLower: tickLower,
            tickUpper: tickUpper,
            amount0Desired: amount0Desired,
            amount1Desired: amount1Desired,
            amount0Min: 0,         // Accept any amount (slippage protection off for initial seed)
            amount1Min: 0,
            recipient: deployer,
            deadline: block.timestamp + 600  // 10 minutes
        });

        (uint256 tokenId, uint128 liquidity, uint256 amount0, uint256 amount1) =
            INonfungiblePositionManager(UNI_NPM).mint(params);

        vm.stopBroadcast();

        console.log("=== Liquidity Position Created ===");
        console.log("NFT Token ID:", tokenId);
        console.log("Liquidity:", uint256(liquidity));
        console.log("Amount0 used:", amount0);
        console.log("Amount1 used:", amount1);
        console.log("Pool address:", pool);
        console.log("==================================");
        console.log("");
        console.log("View your pool position at:");
        console.log("https://app.uniswap.org/pools/<TOKEN_ID>?chain=base");
        console.log("(Replace <TOKEN_ID> with the NFT Token ID above)");
    }
}
