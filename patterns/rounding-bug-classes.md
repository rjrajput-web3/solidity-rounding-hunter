# Rounding Bug Classes

Eight classes that cover most precision findings in DeFi audits.

## 1. Scaled-vs-display mismatch

Internal accounting in scaled units (e.g. 1e18) converted to display/token units (e.g. 1e6 for USDC) with truncation. Repeated conversions leak the remainder.
**Detect:** two different decimal scales for the same quantity; conversion in both directions.
**Fix:** keep one canonical scale; round in the protocol's favor on exit.

## 2. Round-to-zero debt / fee

A borrow, fee, or interest amount below the smallest unit rounds to 0 — free borrow, free withdrawal, zero fee.
**Detect:** division before multiplication; fee = amount * bps / 10000 with small amounts.
**Fix:** round up on amounts owed to the protocol; enforce minimums.

## 3. Share inflation (first-deposit attack)

First depositor deposits 1 wei, donates a large amount, share price explodes; next depositor's shares round to 0.
**Detect:** ERC-4626-style vaults without virtual shares/offset.
**Fix:** virtual shares + virtual assets (OpenZeppelin's `_decimalsOffset`), or dead shares at init.

## 4. Dust-loop extraction

An operation rounds in the user's favor by <1 unit each time; looping extracts unbounded value.
**Detect:** withdraw/redeem paths that round up; claim functions with per-call rounding.
**Fix:** round down on payouts; accumulate dust in protocol's favor.

## 5. Interest accrual truncation

Interest accrued per-block/per-second truncates to 0 for small positions or short intervals — borrowers pay nothing, lenders earn nothing, or vice versa.
**Detect:** `rate * dt / PRECISION` with small `dt` or small principal.
**Fix:** accrue with higher precision internally; settle on interaction with accumulated remainder.

## 6. Reward-per-token precision loss

Staking rewards distributed via reward-per-token accumulator; late/small stakers' rewards truncate to 0, or early stakers capture others' share.
**Detect:** accumulator scaled by 1e18 but rewards small relative to total stake.
**Fix:** higher accumulator precision (1e27+); carry remainders.

## 7. Liquidation boundary rounding

Health factor or collateral ratio rounds across the liquidation threshold: a position that should be liquidatable isn't (bad debt), or a healthy one gets liquidated.
**Detect:** threshold comparisons on rounded ratios; `>=` vs `>` at exact boundary.
**Fix:** compare unrounded values; add explicit boundary tests at threshold ± 1 wei.

## 8. Fee-on-transfer / rebasing mismatch

Accounting assumes amount received == amount sent; fee-on-transfer tokens break the invariant and rounding hides the gap until reserves are short.
**Detect:** deposits credited by parameter amount, not balance delta.
**Fix:** measure balance before/after; credit the delta.

---

For each class: write the boundary test first, then read the code. The test tells you if the class is actually exploitable in this protocol.
