// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {WKX} from "../src/WKX.sol";

/// @notice Deploys the WKX token to Base mainnet.
///         The deployer becomes the owner (bridge operator).
contract DeployWKX is Script {
    function run() external {
        uint256 deployerKey = vm.envUint("DEPLOYER_PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);

        console.log("Deployer address:", deployer);
        console.log("Deploying WKX to Base...");

        vm.startBroadcast(deployerKey);

        WKX token = new WKX(deployer);

        vm.stopBroadcast();

        console.log("-----------------------------------");
        console.log("WKX deployed at:", address(token));
        console.log("Owner:", token.owner());
        console.log("Name:", token.name());
        console.log("Symbol:", token.symbol());
        console.log("Decimals:", token.decimals());
        console.log("-----------------------------------");
        console.log("SAVE THIS ADDRESS! You need it for all future steps.");
    }
}
