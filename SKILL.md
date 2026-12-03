---
name: solidity-rounding-hunter
description: Hunt rounding and precision vulnerabilities in Solidity DeFi contracts (vaults, lending, AMMs, staking) using boundary tests. Use when auditing contracts that do share/asset conversion, scaled balances, interest accrual, or reward distribution.
---

# Solidity Rounding Hunter

Rounding bugs are boundary bugs. Don't fuzz randomly — attack the exact edge of each rounding decision.

## Workflow

1. **Map the math.** List every division, `mulDiv`, scaling conversion, and cast. For each, note: what's being rounded, in whose favor, and at what magnitude (1 wei? 1e12?).
2. **Classify.** Match each site to a bug class in `patterns/rounding-bug-classes.md`.
3. **Boundary-test.** For each site write a two-step test: one call just below the boundary, one just above. Boundaries that matter: 0, 1 wei, scale factor ± 1, first deposit into an empty system, full withdrawal, liquidation threshold ± 1 wei.
4. **Loop it.** Repeat the dust operation 100–10,000 times. Extractable-per-loop × loops = impact. If looping is gas-bound on-chain, model it in the test and say so honestly.
5. **Check the mitigation.** Protocols often add virtual shares, minimum deposits, or rounding-up on debt. Attack one step past the mitigation: does it hold at the *second* boundary (e.g. after a donation changes the ratio)?
6. **Prove impact with numbers.** Final test output must show balances before/after. "Rounding is wrong" is not a finding; "attacker extracted X from Y loops at zero cost" is.

## Severity rules

- **Critical/High:** risk-free value extraction, free borrow, share-price manipulation enabling theft, debt that rounds to zero.
- **Medium:** bounded extraction (gas-limited), griefing via dust, accounting drift that breaks invariants over time.
- **Low/Info:** one-wei drift with no loop amplification. Usually not reportable — say so and move on.

## Anti-patterns (don't report these)

- Rounding that favors the protocol, documented as intended.
- Dust losses the user pays gas to cause themselves.
- Theoretical drift with no reachable state that triggers it.

## Templates

Start from `templates/` — ERC-4626, lending, and staking boundary suites with the loop harness built in. Adapt the mocks to the target's interface; keep the boundary values.
