// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.18;

import "forge-std/Script.sol";
import "forge-std/console.sol";

import {FundraiseVaultFactory} from "../src/FundraiseVaultFactory.sol";
import {MockToken} from "../src/MockToken.sol";

contract DeployFactory is Script {
    MockToken public usdc;

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        usdc = new MockToken("USD Coin", "USDC");
        console.log("Mock USDC deployed at", address(usdc));

        // Deploy factory
        FundraiseVaultFactory factory = new FundraiseVaultFactory(address(usdc));
        console.log("FundraiseVaultFactory deployed at", address(factory));

        // Create a sample vault via the factory
        string[] memory name = new string[](3);
        name[0] = "Nodea";
        name[1] = "Jurga";
        name[2] = "Seyko";

        string[] memory desc = new string[](3);
        desc[0] = "Lending Borrowing Platform with fix rate clob";
        desc[1] = "Web3 Analytics Platform";
        desc[2] = "Web3 Native Banking System";

        uint256[] memory expectedFunds = new uint256[](3);
        expectedFunds[0] = 1_000 * 10 ** 6;
        expectedFunds[1] = 100 * 10 ** 6;
        expectedFunds[2] = 10 * 10 ** 6;

        // Loop and call createVault for each project
        for (uint256 i = 0; i < name.length; i++) {
            factory.createVault(name[i], desc[i], expectedFunds[i]);
        }

        address[] memory vaults = factory.getVaults();
        for (uint256 i = 0; i < vaults.length; i++) {
            console.log("Vault", i, "deployed at", vaults[i]);
        }
        if (vaults.length > 0) console.log("First vault:", vaults[0]);

        vm.stopBroadcast();
    }
}
