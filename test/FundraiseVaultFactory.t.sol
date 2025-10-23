// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/FundraiseVaultFactory.sol";
import "../src/FundraiseVault.sol";
import {MockToken} from "../src/MockToken.sol";

contract FundraiseVaultFactoryTest is Test {
    FundraiseVaultFactory public factory;
    MockToken public usdc;

    function setUp() public {
        usdc = new MockToken("USDC", "USDC");
        factory = new FundraiseVaultFactory(address(usdc));
    }

    function testCreateVault() public {
        string memory name = "Project A";
        string memory desc = "Deskripsi Project";
        uint256 expectedFundUsdc = 1000e6;

        address vaultAddr = factory.createVault(name, desc, expectedFundUsdc);
        assertTrue(vaultAddr != address(0), "Vault address should not be zero");

        address[] memory vaults = factory.getVaults();
        assertEq(vaults.length, 1, "Vaults length should be 1");
        assertEq(vaults[0], vaultAddr, "Vault address should match");

        FundraiseVault vault = FundraiseVault(vaultAddr);
        assertEq(vault.projectName(), name, "Project name should match");
        assertEq(vault.projectDesc(), desc, "Project desc should match");
        assertEq(vault.owner(), address(this), "Owner should be test contract");
        assertEq(vault.expectedFundUsdc(), expectedFundUsdc, "Expected fund should match");
    }
}
