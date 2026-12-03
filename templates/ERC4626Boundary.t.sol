// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @notice Boundary tests for ERC-4626 vaults.
/// Adapt: replace MockVault with the target vault (or a fork of it).
/// The assertions encode the *safe* behavior — a failing assert is a finding.

contract MockAsset is ERC20 {
    constructor() ERC20("Mock", "MCK") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
}

contract MockVault is ERC4626 {
    constructor(IERC20 asset) ERC20("Vault", "VLT") ERC4626(asset) {}
    // Try _decimalsOffset() = 0 vs 6 to see the inflation defense difference.
}

contract ERC4626BoundaryTest is Test {
    MockAsset asset;
    MockVault vault;
    address attacker = makeAddr("attacker");
    address victim = makeAddr("victim");

    function setUp() public {
        asset = new MockAsset();
        vault = new MockVault(asset);
        asset.mint(attacker, 1_000_000 ether);
        asset.mint(victim, 1_000_000 ether);
    }

    /// First-deposit inflation: dust deposit + donation must not zero out the next depositor.
    function test_FirstDepositInflation() public {
        vm.startPrank(attacker);
        asset.approve(address(vault), type(uint256).max);
        vault.deposit(1, attacker); // 1 wei
        asset.transfer(address(vault), 100_000 ether); // donation inflates share price
        vm.stopPrank();

        vm.startPrank(victim);
        asset.approve(address(vault), type(uint256).max);
        uint256 shares = vault.deposit(50_000 ether, victim);
        vm.stopPrank();

        // Victim must receive meaningful shares and be able to exit near whole.
        assertGt(shares, 0, "victim shares rounded to zero: inflation bug");
        uint256 out = vault.redeem(shares, victim, victim);
        assertApproxEqRel(out, 50_000 ether, 0.01e18, "victim lost >1% to rounding");
    }

    /// Dust loop: deposit/withdraw of 1 wei must never create value.
    function test_DustLoopNoValueCreation() public {
        vm.startPrank(attacker);
        asset.approve(address(vault), type(uint256).max);
        uint256 start = asset.balanceOf(attacker);
        for (uint256 i = 0; i < 100; i++) {
            uint256 shares = vault.deposit(1, attacker);
            if (shares > 0) vault.redeem(shares, attacker, attacker);
        }
        uint256 end = asset.balanceOf(attacker);
        vm.stopPrank();
        assertLe(end, start, "dust loop created value");
    }

    /// Round-trip at scale boundaries: in == out (within 1 wei) for odd amounts.
    function testFuzz_RoundTrip(uint256 amount) public {
        amount = bound(amount, 1, 1_000_000 ether);
        vm.startPrank(attacker);
        asset.approve(address(vault), type(uint256).max);
        uint256 shares = vault.deposit(amount, attacker);
        uint256 out = vault.redeem(shares, attacker, attacker);
        vm.stopPrank();
        assertLe(out, amount, "round-trip created value");
        assertGe(out + 1, amount, "round-trip lost more than 1 wei");
    }
}
