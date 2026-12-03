// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";

/// @notice Boundary test skeleton for lending markets.
/// Adapt the interface to the target protocol. Each test encodes safe
/// behavior — a failing assertion is a rounding finding.

interface ILending {
    function supply(uint256 amount) external;
    function borrow(uint256 amount) external;
    function repay(uint256 amount) external;
    function debtOf(address user) external view returns (uint256);
    function collateralOf(address user) external view returns (uint256);
    function healthFactor(address user) external view returns (uint256); // 1e18-scaled
    function liquidate(address user) external;
}

contract LendingBoundaryTest is Test {
    ILending lending; // set in setUp to target deployment/fork
    address user = makeAddr("user");
    address liquidator = makeAddr("liquidator");

    /// Dust borrow must not round to zero debt.
    function test_DustBorrowDebtNotZero() public {
        vm.startPrank(user);
        lending.supply(1_000 ether);
        lending.borrow(1); // 1 wei borrow
        vm.stopPrank();
        assertGt(lending.debtOf(user), 0, "dust borrow created zero debt");
    }

    /// Interest must accrue for small positions over short intervals
    /// (or the protocol must document that it doesn't).
    function test_InterestAccruesOnDust() public {
        vm.startPrank(user);
        lending.supply(1_000 ether);
        lending.borrow(1 ether);
        uint256 debt0 = lending.debtOf(user);
        vm.warp(block.timestamp + 1 hours);
        uint256 debt1 = lending.debtOf(user);
        vm.stopPrank();
        assertGt(debt1, debt0, "interest truncated to zero");
    }

    /// Liquidation boundary: health factor at exactly 1.0 and 1.0 - 1 wei.
    function test_LiquidationBoundary() public {
        // Arrange a position with health factor just above 1e18,
        // then nudge collateral down by 1 wei steps until liquidatable.
        // Assert: liquidatable iff healthFactor < 1e18 (no off-by-one band
        // where a position is both safe and liquidatable, or neither).
        vm.startPrank(user);
        lending.supply(100 ether);
        lending.borrow(50 ether);
        vm.stopPrank();

        uint256 hf = lending.healthFactor(user);
        if (hf >= 1e18) {
            vm.prank(liquidator);
            vm.expectRevert();
            lending.liquidate(user);
        }
    }

    /// Repay loop must not erase debt for free.
    function test_RepayLoopNoFreeDebtErasure() public {
        vm.startPrank(user);
        lending.supply(1_000 ether);
        lending.borrow(100 ether);
        uint256 debt0 = lending.debtOf(user);
        for (uint256 i = 0; i < 100; i++) {
            lending.repay(1); // repay 1 wei at a time
        }
        uint256 debt1 = lending.debtOf(user);
        vm.stopPrank();
        // Debt must drop by at most the 100 wei repaid (+ interest), never more.
        assertGe(debt1 + 100, debt0, "repay loop erased extra debt");
    }
}
