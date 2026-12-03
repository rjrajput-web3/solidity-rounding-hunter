# Solidity Rounding Hunter

A focused Foundry toolkit + agent skill for hunting rounding and precision bugs in DeFi contracts — vaults, lending markets, AMMs, staking. Rounding bugs are small, quiet, and repeatedly worth real money: a one-wei leak per operation compounds into drained reserves, broken share prices, and free borrows.

## The core idea

Most rounding bugs hide at boundaries: dust amounts, first deposits, share-price transitions, liquidation thresholds. This toolkit attacks the exact boundary of the latest fix — take the protocol's own mitigation, then test one step past where it stops working.

## Quickstart

```bash
forge init my-audit && cd my-audit
# copy a template into test/
cp /path/to/solidity-rounding-hunter/templates/ERC4626Boundary.t.sol test/
forge test --match-contract ERC4626Boundary -vvv
```

## What's inside

| Path | What it is |
|---|---|
| `SKILL.md` | Agent skill: rounding-hunt workflow, boundary method, severity rules |
| `patterns/rounding-bug-classes.md` | The 8 rounding bug classes with root cause → detection → fix |
| `patterns/scaled-vs-display.md` | Scaled internal units vs display units mismatch (the classic) |
| `templates/ERC4626Boundary.t.sol` | Boundary tests for ERC-4626 vaults: first deposit, dust, inflation |
| `templates/LendingBoundary.t.sol` | Lending boundary tests: borrow dust, liquidation edge, interest accrual |
| `templates/StakingBoundary.t.sol` | Staking reward-per-token precision tests |

## The boundary method

1. Find where the protocol rounds (every `/`, `mulDiv`, cast, and scale conversion).
2. Determine the rounding direction the protocol *intends* (favor protocol or favor user).
3. Test at the boundary: amount = 1 wei, amount = scale factor ± 1, first-ever deposit, empty vault, maximal dust loops.
4. Loop the dust operation N times. One wei is noise; N wei extracted risk-free is a finding.
5. Prove impact: value extracted, shares inflated, or debt erased — with numbers from the test output.

## License

MIT.
