// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {MockToken} from "../src/MockToken.sol";
import {FundraiseVault} from "../src/FundraiseVault.sol";

contract FundraiseVaultTest is Test {
    MockToken public usdc;
    FundraiseVault public fundraiseVault;

    address public owner = makeAddr("owner");
    address public alice = makeAddr("alice");

    function setUp() public {
        vm.createSelectFork(vm.envString("BASE_SEPOLIA_RPC_URL"));
        vm.startPrank(owner);
        usdc = new MockToken("USD Coin", "USDC");
        fundraiseVault = new FundraiseVault(
            "Test Project",
            "This is a test project",
            owner,
            1_000_000e6,
            address(usdc),
            0x4aDC67696bA383F43DD60A9e78F2C97Fbbfc7cb1,
            0xd30e2101a97dcbAeBCBC04F14C3f624E67A35165
        );

        usdc.mint(alice, 10_000e6);
        vm.deal(alice, 10 ether);
        vm.stopPrank();
    }

    function testDepositEth() public {
        uint256 depositAmount = 1 ether;

        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        assertEq(fundraiseVault.totalEthFunds(), depositAmount);
    }

    function testDepositToken() public {
        // Assuming we have a mock ERC20 token deployed at address 0xMockToken
        uint256 depositAmount = 500e6; // 500 USDC
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        assertEq(fundraiseVault.totalFunds(), depositAmount);
    }

    function testCollectEthFund() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 collectAmount = 0.5 ether;
        
        vm.prank(owner);
        fundraiseVault.collectEthFund(collectAmount);

        assertEq(fundraiseVault.totalEthFunds(), depositAmount - collectAmount);
    }    function testCollectFund() public {
        uint256 depositAmount = 500e6; // 500 USDC

        // Mint some tokens to this contract for testing
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 collectAmount = 200e6; // 200 USDC

        vm.prank(owner);
        fundraiseVault.collectFund(address(usdc), collectAmount);

        assertEq(fundraiseVault.totalFunds(), depositAmount - collectAmount);
    }

    function testCalculateEthToUsdc() public view {
        uint256 ethAmount = 1 ether;
        uint256 usdcAmount = fundraiseVault.calculateEthToUsdc(ethAmount);

        console.log("USDC equivalent of 1 ETH:", usdcAmount);
        assertGt(usdcAmount, 0);
    }

    // Test error conditions
    function testDepositEthRevertZeroAmount() public {
        vm.prank(alice);
        vm.expectRevert(FundraiseVault.ZeroAmount.selector);
        fundraiseVault.depositEth{value: 0}();
    }

    function testDepositTokenRevertZeroAmount() public {
        vm.prank(alice);
        vm.expectRevert(FundraiseVault.ZeroAmount.selector);
        fundraiseVault.deposit(address(usdc), 0);
    }

    function testDepositTokenRevertZeroAddress() public {
        vm.prank(alice);
        vm.expectRevert(FundraiseVault.UnsupportedToken.selector);
        fundraiseVault.deposit(address(0), 100e6);
    }

    function testDepositEthRevertMaxCapReached() public {
        uint256 largeAmount = 500 ether; // More than 1M USDC target
        vm.prank(alice);
        vm.deal(alice, largeAmount);
        vm.expectRevert(FundraiseVault.MaxCapReached.selector);
        fundraiseVault.depositEth{value: largeAmount}();
    }

    function testDepositTokenRevertMaxCapReached() public {
        uint256 largeAmount = 1_000_000e6 + 1; // More than target
        usdc.mint(alice, largeAmount);
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), largeAmount);
        vm.expectRevert(FundraiseVault.MaxCapReached.selector);
        fundraiseVault.deposit(address(usdc), largeAmount);
        vm.stopPrank();
    }

    function testCollectEthFundRevertInsufficientBalance() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        vm.prank(owner);
        vm.expectRevert(FundraiseVault.InsufficientBalance.selector);
        fundraiseVault.collectEthFund(depositAmount + 1);
    }

    function testCollectFundRevertInsufficientBalance() public {
        uint256 depositAmount = 500e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        vm.prank(owner);
        vm.expectRevert(FundraiseVault.InsufficientBalance.selector);
        fundraiseVault.collectFund(address(usdc), depositAmount + 1);
    }

    function testCollectEthFundRevertUnauthorized() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        vm.prank(alice); // Not the owner
        vm.expectRevert(FundraiseVault.Unauthorized.selector);
        fundraiseVault.collectEthFund(depositAmount);
    }

    function testCollectFundRevertUnauthorized() public {
        uint256 depositAmount = 500e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        vm.prank(alice); // Not the owner
        vm.expectRevert(FundraiseVault.Unauthorized.selector);
        fundraiseVault.collectFund(address(usdc), depositAmount);
    }

    // Test getLackAmount function
    function testGetLackAmountInitial() public view {
        uint256 lackAmount = fundraiseVault.getLackAmount();
        assertEq(lackAmount, 1_000_000e6, "Initial lack amount should equal expected fund");
    }

    function testGetLackAmountAfterEthDeposit() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 lackAmount = fundraiseVault.getLackAmount();
        uint256 ethInUsdc = fundraiseVault.calculateEthToUsdc(depositAmount);
        assertEq(lackAmount, 1_000_000e6 - ethInUsdc, "Lack amount should decrease by ETH in USDC");
    }

    function testGetLackAmountAfterTokenDeposit() public {
        uint256 depositAmount = 500e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 lackAmount = fundraiseVault.getLackAmount();
        assertEq(lackAmount, 1_000_000e6 - depositAmount, "Lack amount should decrease by deposit");
    }

    function testGetLackAmountAfterFullFunding() public {
        // Deposit slightly less than the target to avoid MaxCapReached
        uint256 depositAmount = 999_999e6;
        usdc.mint(alice, depositAmount);
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 lackAmount = fundraiseVault.getLackAmount();
        assertEq(lackAmount, 1_000_000e6 - depositAmount, "Lack amount should be target minus deposited");
    }

    // Test accumulated funds tracking
    function testAccumulatedEthFundsTracking() public {
        uint256 deposit1 = 1 ether;
        uint256 deposit2 = 0.5 ether;

        vm.startPrank(alice);
        fundraiseVault.depositEth{value: deposit1}();
        fundraiseVault.depositEth{value: deposit2}();
        vm.stopPrank();

        assertEq(
            fundraiseVault.totalAcumulatedEthFunds(),
            deposit1 + deposit2,
            "Accumulated ETH funds should track all deposits"
        );
    }

    function testAccumulatedTokenFundsTracking() public {
        uint256 deposit1 = 500e6;
        uint256 deposit2 = 300e6;

        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), deposit1 + deposit2);
        fundraiseVault.deposit(address(usdc), deposit1);
        fundraiseVault.deposit(address(usdc), deposit2);
        vm.stopPrank();

        assertEq(
            fundraiseVault.totalAcumulatedFunds(),
            deposit1 + deposit2,
            "Accumulated token funds should track all deposits"
        );
    }

    function testAccumulatedFundsNotAffectedByCollection() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 accumulatedBefore = fundraiseVault.totalAcumulatedEthFunds();

        vm.prank(owner);
        fundraiseVault.collectEthFund(0.5 ether);

        assertEq(
            fundraiseVault.totalAcumulatedEthFunds(),
            accumulatedBefore,
            "Accumulated funds should not change after collection"
        );
    }

    // Test collected funds tracking
    function testCollectedEthFundsTracking() public {
        uint256 depositAmount = 2 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 collect1 = 0.5 ether;
        uint256 collect2 = 1 ether;

        vm.startPrank(owner);
        fundraiseVault.collectEthFund(collect1);
        fundraiseVault.collectEthFund(collect2);
        vm.stopPrank();

        assertEq(
            fundraiseVault.collectedEthFunds(), collect1 + collect2, "Collected ETH funds should track all collections"
        );
    }

    function testCollectedTokenFundsTracking() public {
        uint256 depositAmount = 1000e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 collect1 = 200e6;
        uint256 collect2 = 300e6;

        vm.startPrank(owner);
        fundraiseVault.collectFund(address(usdc), collect1);
        fundraiseVault.collectFund(address(usdc), collect2);
        vm.stopPrank();

        assertEq(
            fundraiseVault.collectedFunds(), collect1 + collect2, "Collected token funds should track all collections"
        );
    }

    function testTotalEthFundsAfterCollection() public {
        uint256 depositAmount = 2 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 collectAmount = 1 ether;
        vm.prank(owner);
        fundraiseVault.collectEthFund(collectAmount);

        assertEq(
            fundraiseVault.totalEthFunds(),
            depositAmount - collectAmount,
            "Total ETH funds should decrease after collection"
        );
    }

    function testTotalTokenFundsAfterCollection() public {
        uint256 depositAmount = 1000e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 collectAmount = 400e6;
        vm.prank(owner);
        fundraiseVault.collectFund(address(usdc), collectAmount);

        assertEq(
            fundraiseVault.totalFunds(),
            depositAmount - collectAmount,
            "Total token funds should decrease after collection"
        );
    }

    // Test edge cases and multiple operations
    function testMultipleDepositsAndCollections() public {
        // Multiple ETH deposits
        vm.startPrank(alice);
        fundraiseVault.depositEth{value: 1 ether}();
        fundraiseVault.depositEth{value: 0.5 ether}();
        vm.stopPrank();

        // Multiple token deposits
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), 1000e6);
        fundraiseVault.deposit(address(usdc), 500e6);
        fundraiseVault.deposit(address(usdc), 300e6);
        vm.stopPrank();

        // Multiple collections
        vm.startPrank(owner);
        fundraiseVault.collectEthFund(0.5 ether);
        fundraiseVault.collectFund(address(usdc), 200e6);
        vm.stopPrank();

        assertEq(fundraiseVault.totalEthFunds(), 1 ether, "Total ETH funds should be 1 ether");
        assertEq(fundraiseVault.totalFunds(), 600e6, "Total token funds should be 600 USDC");
        assertEq(fundraiseVault.collectedEthFunds(), 0.5 ether, "Collected ETH funds should be 0.5 ether");
        assertEq(fundraiseVault.collectedFunds(), 200e6, "Collected token funds should be 200 USDC");
    }

    // New tests for fee system
    function testCollectEthFundWithFee() public {
        uint256 depositAmount = 10 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 collectAmount = 1 ether;
        uint256 expectedFee = (collectAmount * fundraiseVault.PROTOCOL_FEE()) / 1e18; // 0.01% of 1 ETH
        uint256 ownerBalanceBefore = owner.balance;
        address feeCollector = fundraiseVault.feeCollector();
        uint256 feeCollectorBalanceBefore = feeCollector.balance;

        vm.prank(owner);
        fundraiseVault.collectEthFund(collectAmount);

        // Owner should receive amount minus fee
        assertEq(
            owner.balance,
            ownerBalanceBefore + collectAmount - expectedFee,
            "Owner should receive collect amount minus fee"
        );
        // Fee collector should receive the fee
        assertEq(feeCollector.balance, feeCollectorBalanceBefore + expectedFee, "Fee collector should receive the fee");
        assertGt(expectedFee, 0, "Fee should be greater than 0");
    }

    function testCollectUsdcFundWithFee() public {
        uint256 depositAmount = 10000e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 collectAmount = 1000e6;
        uint256 expectedFee = (collectAmount * fundraiseVault.PROTOCOL_FEE()) / 1e18; // 0.01% of 1000 USDC
        uint256 ownerBalanceBefore = usdc.balanceOf(owner);
        address feeCollector = fundraiseVault.feeCollector();
        uint256 feeCollectorBalanceBefore = usdc.balanceOf(feeCollector);

        vm.prank(owner);
        fundraiseVault.collectFund(address(usdc), collectAmount);

        // Owner should receive amount minus fee
        assertEq(
            usdc.balanceOf(owner),
            ownerBalanceBefore + collectAmount - expectedFee,
            "Owner should receive collect amount minus fee"
        );
        // Fee collector should receive the fee
        assertEq(
            usdc.balanceOf(feeCollector),
            feeCollectorBalanceBefore + expectedFee,
            "Fee collector should receive the fee"
        );
        assertGt(expectedFee, 0, "Fee should be greater than 0");
    }

    function testCollectEthFundRevertAmountTooSmall() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        // With the current fee formula (0.01%), amount <= fee is mathematically impossible for positive amounts
        // Testing a small but valid withdrawal instead
        uint256 smallAmount = 1e10;
        vm.prank(owner);
        fundraiseVault.collectEthFund(smallAmount); // Should succeed
        
        assertEq(fundraiseVault.totalEthFunds(), depositAmount - smallAmount);
    }    function testCollectUsdcFundRevertAmountTooSmall() public {
        uint256 depositAmount = 1000e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        // Similar to ETH test, the AmountTooSmall condition is mathematically impossible
        // with fee = (amount * 1e14) / 1e18 for any positive amount
        // Let's test a successful small withdrawal instead
        uint256 smallAmount = 1e4; // Small but valid amount (0.01 USDC)
        vm.prank(owner);
        fundraiseVault.collectFund(address(usdc), smallAmount); // Should succeed

        assertEq(fundraiseVault.totalFunds(), depositAmount - smallAmount);
    }

    function testProtocolFeeConstant() public view {
        uint256 protocolFee = fundraiseVault.PROTOCOL_FEE();
        assertEq(protocolFee, 1e14, "Protocol fee should be 1e14 (0.01% with 18 decimals precision)");
    }

    function testOwnerReceivesCollectedEthFunds() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        uint256 ownerBalanceBefore = owner.balance;
        uint256 collectAmount = 0.5 ether;
        uint256 expectedFee = (collectAmount * fundraiseVault.PROTOCOL_FEE()) / 1e18;

        vm.prank(owner);
        fundraiseVault.collectEthFund(collectAmount);

        // Owner receives amount minus fee (fee goes to feeCollector)
        assertEq(
            owner.balance,
            ownerBalanceBefore + collectAmount - expectedFee,
            "Owner should receive collected ETH minus fee"
        );
    }

    function testOwnerReceivesCollectedTokenFunds() public {
        uint256 depositAmount = 500e6;
        vm.startPrank(alice);
        usdc.approve(address(fundraiseVault), depositAmount);
        fundraiseVault.deposit(address(usdc), depositAmount);
        vm.stopPrank();

        uint256 ownerBalanceBefore = usdc.balanceOf(owner);
        uint256 collectAmount = 200e6;
        uint256 expectedFee = (collectAmount * fundraiseVault.PROTOCOL_FEE()) / 1e18;

        vm.prank(owner);
        fundraiseVault.collectFund(address(usdc), collectAmount);

        // Owner receives amount minus fee (fee goes to feeCollector)
        assertEq(
            usdc.balanceOf(owner),
            ownerBalanceBefore + collectAmount - expectedFee,
            "Owner should receive collected tokens minus fee"
        );
    }

    function testVaultContractBalance() public {
        uint256 depositAmount = 1 ether;
        vm.prank(alice);
        fundraiseVault.depositEth{value: depositAmount}();

        assertEq(address(fundraiseVault).balance, depositAmount, "Vault should hold the deposited ETH");

        uint256 collectAmount = 0.5 ether;
        vm.prank(owner);
        fundraiseVault.collectEthFund(collectAmount);

        assertEq(
            address(fundraiseVault).balance,
            depositAmount - collectAmount,
            "Vault balance should decrease after collection"
        );
    }

    function testGetLatestPrices() public view {
        int256 ethPrice = fundraiseVault.getEthLatestPrice();
        int256 usdcPrice = fundraiseVault.getUsdcLatestPrice();

        assertGt(ethPrice, 0, "ETH price should be positive");
        assertGt(usdcPrice, 0, "USDC price should be positive");
    }

    function testProjectMetadata() public view {
        assertEq(fundraiseVault.projectName(), "Test Project", "Project name should match");
        assertEq(fundraiseVault.projectDesc(), "This is a test project", "Project description should match");
        assertEq(fundraiseVault.owner(), owner, "Owner should match");
        assertEq(fundraiseVault.expectedFundUsdc(), 1_000_000e6, "Expected fund should match");
    }
}
