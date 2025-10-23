// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.18;

import "forge-std/Test.sol";
import {FundraiseVaultFactory} from "../src/FundraiseVaultFactory.sol";
import {MockToken} from "../src/MockToken.sol";

contract DeployFactoryTest is Test {
    FundraiseVaultFactory factory;
    MockToken usdc;

    string[] names;
    string[] descs;
    uint256[] expectedFunds;

    function setUp() public {
        usdc = new MockToken("USD Coin", "USDC");
        factory = new FundraiseVaultFactory(address(usdc));

        names = new string[](3);
        names[0] = "Nodea";
        names[1] = "Jurga";
        names[2] = "Seyko";

        descs = new string[](3);
        descs[0] = "Lending Borrowing Platform with fix rate clob";
        descs[1] = "Web3 Analytics Platform";
        descs[2] = "Web3 Native Banking System";

        expectedFunds = new uint256[](3);
        expectedFunds[0] = 20_000_000 * 10 ** 6;
        expectedFunds[1] = 5_000_000 * 10 ** 6;
        expectedFunds[2] = 10_000_000 * 10 ** 6;
    }

    function testDeploymentCreatesVaults() public {
        for (uint256 i = 0; i < names.length; i++) {
            factory.createVault(names[i], descs[i], expectedFunds[i]);
        }
        address[] memory vaults = factory.getVaults();
        assertEq(vaults.length, 3, "Should have created 3 vaults");
    }
}
