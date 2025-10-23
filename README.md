# Jaqen.xyz - Decentralized Fundraising Platform

A decentralized fundraising platform for crypto and Web3 projects to collect donations in ETH and USDC with transparent tracking and Chainlink price feed integration.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Smart Contracts](#smart-contracts)
- [Getting Started](#getting-started)
- [Development](#development)
- [Testing](#testing)
- [Deployment](#deployment)
- [Technical Details](#technical-details)
- [License](#license)

## Overview

Jaqen.xyz is a fundraising platform built on Ethereum-compatible blockchains (currently deployed on Base Sepolia testnet). The platform allows project creators to create fundraising vaults that accept both ETH and USDC donations, with automatic price conversion using Chainlink oracles.

### Core Workflow

1. **Create Vault**: Project creators deploy a fundraising vault through the Factory contract
2. **Accept Donations**: Contributors deposit ETH or USDC into the vault
3. **Track Progress**: System tracks individual contributions, lifetime accumulation, and progress toward funding goals
4. **Withdraw Funds**: Vault owners can withdraw collected funds (minus a 0.01% protocol fee)
5. **Fee Collection**: Platform collects fees in a dedicated fee collector wallet

## Features

- **Multi-Asset Support**: Accepts both ETH and USDC contributions
- **Price Oracle Integration**: Uses Chainlink price feeds for accurate ETH/USDC conversion
- **Capped Fundraising**: Each vault has a configurable target amount to prevent over-funding
- **Transparent Tracking**: Separates lifetime accumulated funds from current available balance
- **Decentralized Control**: Vault owners have full control over fund withdrawals
- **Protocol Fees**: 0.01% fee on withdrawals to sustain platform operations
- **Factory Pattern**: Efficient vault creation with centralized registry

## Architecture

```
┌─────────────────────────────────────────────────┐
│        FundraiseVaultFactory                    │
│  - Creates new FundraiseVault instances         │
│  - Tracks all vaults globally                   │
│  - Maps vaults to creators                      │
└─────────────┬───────────────────────────────────┘
              │
              │ creates
              ▼
┌─────────────────────────────────────────────────┐
│           FundraiseVault                        │
│  - Accepts ETH and USDC deposits                │
│  - Tracks per-contributor amounts               │
│  - Integrates Chainlink price feeds             │
│  - Handles withdrawals with fees                │
└─────────────────────────────────────────────────┘
              │
              │ uses
              ▼
┌─────────────────────────────────────────────────┐
│         Chainlink Price Feeds                   │
│  - ETH/USD: Base Sepolia                        │
│  - USDC/USD: Base Sepolia                       │
└─────────────────────────────────────────────────┘
```

## Smart Contracts

### FundraiseVaultFactory.sol

Factory contract for creating and managing multiple fundraising vaults.

**Key Functions:**
- `createVault(string projectName, string projectDesc, uint256 expectedFundUsdc)` - Creates a new fundraising vault

**Events:**
- `VaultCreated(address indexed vault, address indexed owner, string projectName)`

### FundraiseVault.sol

Individual fundraising vault that handles deposits and withdrawals.

**Key Functions:**
- `depositEth()` - Accept ETH donations (payable)
- `deposit(address tokenIn, uint256 amount)` - Accept USDC donations
- `collectEthFund(uint256 amount)` - Owner withdraws ETH (with 0.01% fee)
- `collectFund(address tokenIn, uint256 amount)` - Owner withdraws USDC (with 0.01% fee)
- `calculateEthToUsdc(uint256 ethAmount)` - Convert ETH to USDC using Chainlink
- `getLackAmount()` - Calculate remaining funds needed to reach goal
- `getEthLatestPrice()` - Query current ETH price from Chainlink
- `getUsdcLatestPrice()` - Query current USDC price from Chainlink

**State Variables:**
- `totalEthFunds` / `totalFunds` - Current vault balance (affected by withdrawals)
- `totalAcumulatedEthFunds` / `totalAcumulatedFunds` - Lifetime contribution totals
- `expectedFundUsdc` - Funding goal in USDC
- `contributeOf[address]` - Per-contributor tracking
- `collectedEthFunds` / `collectedFunds` - Total withdrawn amounts

**Fee Mechanism:**
- Protocol fee: 0.01% (1e14 with 18-decimal precision)
- Fee collector: `0x746182D0Cccc5CeFc69853bb0325C850029388C0`
- Applied on all withdrawals (both ETH and USDC)

### ContributorNFT.sol

Placeholder for future NFT features to reward contributors (not yet implemented).

### MockToken.sol

Mock ERC-20 token for testing purposes (simulates USDC with 6 decimals).

## Getting Started

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Git with submodules support
- Access to Base Sepolia RPC endpoint
- Private key for deployment

### Installation

1. Clone the repository with submodules:
```bash
git clone --recursive https://github.com/yourusername/jaqen.xyz-contract.git
cd jaqen.xyz-contract/contract
```

2. If you already cloned without `--recursive`, initialize submodules:
```bash
git submodule update --init --recursive
```

3. Install dependencies (submodules):
```bash
forge install
```

4. Set up environment variables:
```bash
cp .env.example .env
# Edit .env with your values:
# - PRIVATE_KEY=your_private_key
# - BASE_SEPOLIA_RPC_URL=your_rpc_url
# - ETHERSCAN_API_KEY=your_api_key (optional, for verification)
```

## Development

### Build

Compile all contracts:
```bash
forge build
```

Build with size report:
```bash
forge build --sizes
```

### Format

Format code according to project standards:
```bash
forge fmt
```

Check formatting without modifying:
```bash
forge fmt --check
```

### Local Development

Run a local Ethereum node:
```bash
anvil
```

## Testing

The project includes comprehensive test coverage with 40+ test cases.

### Run All Tests

```bash
forge test
```

### Run Tests with Verbosity

```bash
forge test -vvv
```

### Run Specific Test File

```bash
forge test --match-path test/FundraiseVault.t.sol
```

### Run Specific Test Function

```bash
forge test --match-test testDepositEth
```

### Generate Gas Snapshots

```bash
forge snapshot
```

### Test Coverage

```bash
forge coverage
```

### Test Structure

- `test/FundraiseVaultFactory.t.sol` - Factory creation tests
- `test/FundraiseVault.t.sol` - Core vault functionality (40+ tests covering):
  - ETH and USDC deposits
  - Owner withdrawals and permissions
  - Fee calculations
  - Price conversions
  - Edge cases and error conditions
  - Accumulated vs current fund tracking
- `test/DeployFactory.t.sol` - Deployment script verification

## Deployment

### Deploy to Base Sepolia

Using the included deployment script:

```bash
forge script script/DeployFactory.s.sol:DeployFactory \
  --rpc-url base-sepolia-rpc \
  --broadcast \
  --verify
```

The deployment script will:
1. Deploy MockToken (USDC for testing)
2. Deploy FundraiseVaultFactory
3. Create 3 sample vaults:
   - **Nodea** - Lending/Borrowing Platform ($1,000,000 target)
   - **Jurga** - Web3 Analytics Platform ($100,000 target)
   - **Seyko** - Web3 Banking System ($10,000 target)

### Deployment Records

Deployment transaction history is stored in:
```
broadcast/DeployFactory.s.sol/84532/run-latest.json
```

### Deployed Contracts (Base Sepolia)

**Core Contracts:**
- Mock USDC: [`0x4dE0E7554DC88Dd10CCecAd2b66E128d598E31E9`](https://sepolia.basescan.org/address/0x4dE0E7554DC88Dd10CCecAd2b66E128d598E31E9)
- FundraiseVaultFactory: [`0xDaDB3e82D4Fd2Dbf94A53Af50A2C64d0c511322D`](https://sepolia.basescan.org/address/0xDaDB3e82D4Fd2Dbf94A53Af50A2C64d0c511322D)

**Sample Fundraising Vaults:**
- Vault 0 (Nodea - Lending/Borrowing Platform): [`0xC1c8848Df03A6480Aa7b3E464776F82018777B3F`](https://sepolia.basescan.org/address/0xC1c8848Df03A6480Aa7b3E464776F82018777B3F)
- Vault 1 (Jurga - Web3 Analytics Platform): [`0x62CED4f590CFDbD9147CB8A6D588cf1d9E790625`](https://sepolia.basescan.org/address/0x62CED4f590CFDbD9147CB8A6D588cf1d9E790625)
- Vault 2 (Seyko - Web3 Banking System): [`0x75a2B987094820dcF6eF01E198d7BebF1C84dAd4`](https://sepolia.basescan.org/address/0x75a2B987094820dcF6eF01E198d7BebF1C84dAd4)

### Verify Contracts

If `--verify` wasn't used during deployment:

```bash
forge verify-contract \
  --chain-id 84532 \
  --num-of-optimizations 200 \
  --constructor-args $(cast abi-encode "constructor(address,address)" <ETH_PRICE_FEED> <USDC_PRICE_FEED>) \
  <CONTRACT_ADDRESS> \
  src/FundraiseVault.sol:FundraiseVault \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## Technical Details

### Network Configuration

**Base Sepolia Testnet:**
- Chain ID: `84532`
- ETH/USD Price Feed: `0x4aDC67696bA383F43DD60A9e78F2C97Fbbfc7cb1`
- USDC/USD Price Feed: `0xd30e2101a97dcbAeBCBC04F14C3f624E67A35165`

### Dependencies

The project uses the following external libraries via git submodules:

- **forge-std** - Foundry testing standard library
- **openzeppelin-contracts** - Standard implementations (ERC20, Ownable, SafeERC20)
- **openzeppelin-contracts-upgradeable** - Upgradeable contract patterns
- **chainlink-evm** - Chainlink oracle interfaces

### Solidity Configuration

- **Compiler Version**: `0.8.30`
- **Optimization**: Enabled with 200 runs
- **License**: UNLICENSED (update as needed)

### Path Remappings

```
@openzeppelin=lib/openzeppelin-contracts/
@openzeppelin-upgradeable=lib/openzeppelin-contracts-upgradeable/
@chainlink/contracts/=lib/chainlink-evm/contracts/
```

### CI/CD

GitHub Actions workflow (`.github/workflows/test.yml`) runs on every push:
1. Format check (`forge fmt --check`)
2. Build with size report (`forge build --sizes`)
3. Full test suite (`forge test -vvv`)

## Project Structure

```
contract/
├── src/                          # Smart contracts
│   ├── FundraiseVaultFactory.sol # Factory contract
│   ├── FundraiseVault.sol        # Vault implementation
│   ├── ContributorNFT.sol        # NFT placeholder
│   └── MockToken.sol             # Test token
├── script/
│   └── DeployFactory.s.sol       # Deployment script
├── test/                         # Test suite
│   ├── FundraiseVaultFactory.t.sol
│   ├── FundraiseVault.t.sol
│   └── DeployFactory.t.sol
├── lib/                          # Dependencies (git submodules)
│   ├── forge-std/
│   ├── openzeppelin-contracts/
│   ├── openzeppelin-contracts-upgradeable/
│   └── chainlink-evm/
├── broadcast/                    # Deployment records
├── foundry.toml                  # Foundry configuration
├── remappings.txt                # Import path mappings
└── .env                          # Environment variables (not committed)
```

## Interacting with Contracts

### Using Cast

Get vault information:
```bash
cast call <VAULT_ADDRESS> "totalFunds()(uint256)" --rpc-url $BASE_SEPOLIA_RPC_URL
```

Deposit ETH:
```bash
cast send <VAULT_ADDRESS> "depositEth()" --value 1ether --private-key $PRIVATE_KEY --rpc-url $BASE_SEPOLIA_RPC_URL
```

Check funding progress:
```bash
cast call <VAULT_ADDRESS> "getLackAmount()(uint256)" --rpc-url $BASE_SEPOLIA_RPC_URL
```

## Security Considerations

- All withdrawals are restricted to vault owners via `Ownable` pattern
- SafeERC20 is used for all ERC-20 transfers to prevent token-related vulnerabilities
- Chainlink price feeds provide decentralized and tamper-resistant price data
- Custom errors provide gas-efficient error handling
- Comprehensive test coverage includes edge cases and error conditions

**Note**: This project has not undergone a formal security audit. Use at your own risk in production environments.

## Future Enhancements

Based on the codebase structure, planned features include:

- **Contributor NFTs**: Implement NFT rewards for contributors
- **Milestone-based Releases**: Allow funds to be released based on project milestones
- **Governance**: Add DAO-like voting for fund release decisions
- **Multi-network Support**: Deploy to additional EVM-compatible chains
- **Enhanced Analytics**: On-chain metrics for funding progress and contributor statistics

## Resources

- [Foundry Documentation](https://book.getfoundry.sh/)
- [Chainlink Price Feeds](https://docs.chain.link/data-feeds/price-feeds)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Base Network](https://docs.base.org/)

## License

UNLICENSED - Update license information as needed for your project.

Built with [Foundry](https://book.getfoundry.sh/) | Powered by [Chainlink](https://chain.link/) | Deployed on [Base](https://base.org/)
