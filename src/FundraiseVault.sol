// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

contract FundraiseVault {
    using SafeERC20 for IERC20;

    uint256 public totalAcumulatedEthFunds;
    uint256 public totalAcumulatedFunds;

    uint256 public expectedFundUsdc;
    uint256 public totalEthFunds;
    uint256 public totalFunds;
    mapping(address => uint256) public contributeOf;

    uint256 public collectedEthFunds;
    uint256 public collectedFunds;

    string public projectName;
    string public projectDesc;
    address public owner;
    address public usdc;

    uint256 public constant PROTOCOL_FEE = 1e14; // 0.01% with 18-decimal precision (0.0001 * 1e18)
    address public constant feeCollector = address(0x746182D0Cccc5CeFc69853bb0325C850029388C0);

    AggregatorV3Interface public ethPriceFeed;
    AggregatorV3Interface public usdcPriceFeed;

    event VaultEthFundsDeposited(address indexed sender, uint256 amount);
    event VaultFundsDeposited(address indexed sender, uint256 amount);
    event VaultEthFundWithdrawn(address indexed receiver, uint256 amount);
    event VaultFundWithdrawn(address indexed receiver, uint256 amount);

    error InsufficientBalance();
    error MaxCapReached();
    error Unauthorized();
    error UnsupportedToken();
    error ZeroAmount();
    error WithdrawalFailed();
    error AmountTooSmall();

    constructor(
        string memory _projectName,
        string memory _projectDesc,
        address _owner,
        uint256 _expectedFundUsdc,
        address _usdc,
        address _ethPriceFeed,
        address _usdcPriceFeed
    ) {
        projectName = _projectName;
        projectDesc = _projectDesc;
        owner = _owner;
        expectedFundUsdc = _expectedFundUsdc;
        usdc = _usdc;
        ethPriceFeed = AggregatorV3Interface(_ethPriceFeed);
        usdcPriceFeed = AggregatorV3Interface(_usdcPriceFeed);
    }

    function depositEth() external payable {
        if (msg.value == 0) revert ZeroAmount();
        if (calculateEthToUsdc(msg.value) > getLackAmount()) revert MaxCapReached();

        totalEthFunds += msg.value;
        totalAcumulatedEthFunds += msg.value;
        contributeOf[msg.sender] += calculateEthToUsdc(msg.value);

        emit VaultEthFundsDeposited(msg.sender, msg.value);
    }

    function deposit(address tokenIn, uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (tokenIn != usdc) revert UnsupportedToken();
        if (amount > getLackAmount()) revert MaxCapReached();

        IERC20(tokenIn).transferFrom(msg.sender, address(this), amount);

        totalFunds += amount;
        totalAcumulatedFunds += amount;
        contributeOf[msg.sender] += amount;

        emit VaultFundsDeposited(msg.sender, amount);
    }

    function collectEthFund(uint256 amount) external onlyOwner {
        if (amount > totalEthFunds) revert InsufficientBalance();

        // Calculate fee: 0.01% = amount * 1e14 / 1e18
        uint256 fee = (amount * PROTOCOL_FEE) / 1e18;
        if (amount <= fee) revert AmountTooSmall();

        collectedEthFunds += amount;
        totalEthFunds -= amount;

        uint256 amountAfterFee = amount - fee;

        (bool feeSent,) = payable(feeCollector).call{value: fee}("");
        if (!feeSent) revert WithdrawalFailed();

        (bool success,) = payable(msg.sender).call{value: amountAfterFee}("");
        if (!success) revert WithdrawalFailed();

        emit VaultEthFundWithdrawn(msg.sender, amountAfterFee);
    }

    function collectFund(address tokenIn, uint256 amount) external onlyOwner {
        if (amount > totalFunds) revert InsufficientBalance();
        if (tokenIn != usdc) revert UnsupportedToken();

        // Calculate fee: 0.01% = amount * 1e14 / 1e18
        uint256 fee = (amount * PROTOCOL_FEE) / 1e18;
        if (amount <= fee) revert AmountTooSmall();

        totalFunds -= amount;
        collectedFunds += amount;

        uint256 amountAfterFee = amount - fee;

        // Send fee to feeCollector, remainder to admin
        IERC20(tokenIn).safeTransfer(feeCollector, fee);
        IERC20(tokenIn).safeTransfer(msg.sender, amountAfterFee);

        emit VaultFundWithdrawn(msg.sender, amountAfterFee);
    }

    function calculateEthToUsdc(uint256 ethAmount) public view returns (uint256) {
        int256 ethPrice = getEthLatestPrice(); // ETH/USD price with 8 decimals
        int256 usdcPrice = getUsdcLatestPrice(); // USDC/USD price with 8 decimals

        // Step 1: Convert ETH to USD
        // ethAmount (18 decimals) * ethPrice (8 decimals) / 1e8 = USD value (18 decimals)
        uint256 usdValue = (ethAmount * uint256(ethPrice)) / 1e8;

        // Step 2: Convert USD to USDC
        // usdValue (18 decimals) * 1e8 / usdcPrice (8 decimals) = USDC amount (18 decimals)
        // Then adjust to USDC's 6 decimals by dividing by 1e12
        uint256 ethAmountInUsdc = (usdValue * 1e8) / (uint256(usdcPrice) * 1e12);

        return ethAmountInUsdc;
    }

    function getLackAmount() public view returns (uint256) {
        uint256 totalRaisedUsdc = totalAcumulatedFunds + calculateEthToUsdc(totalAcumulatedEthFunds);
        if (totalRaisedUsdc >= expectedFundUsdc) {
            return 0;
        } else {
            return expectedFundUsdc - totalRaisedUsdc;
        }
    }

    function getEthLatestPrice() public view returns (int256) {
        (, int256 answer,,,) = ethPriceFeed.latestRoundData();
        return answer;
    }

    function getUsdcLatestPrice() public view returns (int256) {
        (, int256 answer,,,) = usdcPriceFeed.latestRoundData();
        return answer;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }
}
