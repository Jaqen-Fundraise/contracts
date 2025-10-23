// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import "./FundraiseVault.sol";

contract FundraiseVaultFactory {
    address public usdc;

    address[] public allVaults;
    mapping(address => address[]) public ownerToVaults;

    address public constant ethPriceFeed = 0x4aDC67696bA383F43DD60A9e78F2C97Fbbfc7cb1;
    address public constant usdcPriceFeed = 0xd30e2101a97dcbAeBCBC04F14C3f624E67A35165;

    event VaultCreated(address indexed vault, address indexed owner, string projectName, string projectDesc);

    constructor(address _usdc) {
        usdc = _usdc;
    }

    function createVault(string memory projectName, string memory projectDesc, uint256 expectedFundUsdc)
        external
        returns (address vault)
    {
        vault = address(
            new FundraiseVault(
                projectName, projectDesc, msg.sender, expectedFundUsdc, usdc, ethPriceFeed, usdcPriceFeed
            )
        );
        allVaults.push(vault);
        ownerToVaults[msg.sender].push(vault);

        emit VaultCreated(vault, msg.sender, projectName, projectDesc);
    }

    function getVaults() external view returns (address[] memory) {
        return allVaults;
    }
}
