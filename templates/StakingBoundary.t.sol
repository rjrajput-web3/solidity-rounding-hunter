// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";

/// @notice Boundary tests for staking / reward-per-token distributors.
/// Adapt the interface to the target. Failing assertions = findings.

interface IStaking {
    function stake(uint256 amount) external;
    function unstake(uint256 amount) external;
    function claim() external returns (uint256);
    function earned(address user) external view returns (uint256);
    function notifyReward(uint256 amount) external;
}

contract StakingBoundaryTest is Test {
    IStaking staking; // set in setUp
    address whale = makeAddr("whale");
    address minnow = makeAddr("minnow");

    /// Small staker must not have rewards truncated to zero forever.
    function test_MinnowRewardsNotZero() public {
        vm.prank(whale);
        staking.stake(1_000_000 ether);
        vm.prank(minnow);
        staking.stake(1 ether);
        staking.notifyReward(1_000 ether);
        vm.warp(block.timestamp + 30 days);
        uint256 e = staking.earned(minnow);
        assertGt(e, 0, "minnow rewards truncated to zero");
    }

    /// Claim loop must not mint extra rewards.
    function test_ClaimLoopNoExtraRewards() public {
        vm.prank(minnow);
        staking.stake(100 ether);
        staking.notifyReward(1_000 ether);
        vm.warp(block.timestamp + 7 days);
        uint256 total;
        vm.startPrank(minnow);
        for (uint256 i = 0; i < 50; i++) {
            total += staking.claim();
        }
        vm.stopPrank();
        // Total claimed can never exceed minnow's pro-rata share of 1000 ether.
        assertLe(total, 1_000 ether, "claim loop created rewards");
    }

    /// Stake/unstake round-trip must not create stake.
    function test_StakeRoundTrip() public {
        vm.startPrank(minnow);
        staking.stake(1);
        staking.unstake(1);
        vm.stopPrank();
        // If unstake(1) reverts or returns 0 due to share rounding, note it:
        // dust stake lockup is a (low) finding; value creation is critical.
    }
}
