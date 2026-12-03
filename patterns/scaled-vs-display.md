# Scaled vs Display Units — Deep Dive

The single most common rounding bug class in lending and vault protocols.

## The setup

Protocols track balances internally at high precision (scaled by 1e18 or 1e27) and convert to token units (USDC = 1e6, WBTC = 1e8) at the edges. Every conversion truncates. The bug is rarely the truncation itself — it's *asymmetric* truncation:

- Deposit: display → scaled rounds **down** (user loses dust — fine).
- Withdraw: scaled → display rounds **down** (user loses dust — fine).
- **Bug:** one direction rounds **up**, or a third path (liquidation, fee, reward) converts with a different rule than deposit/withdraw.

## The two-step boundary test

1. Deposit exactly `scale + 1` display units. Note scaled balance.
2. Withdraw everything. If display-out > display-in, value was created. Loop it.

Then the donation variant:

1. Deposit dust. Donate a large amount directly to the contract (changes the ratio without minting shares).
2. Second user deposits a normal amount. Check shares received — 0 or near-0 shares = inflation bug.

## What to grep for

```
mulDiv / mulDivUp / mulDivDown
* 1e18 / / 1e18        (and 1e27, 1e12, 1e6)
toScaled / fromScaled / convertToShares / convertToAssets
rayMul / rayDiv / wadMul / wadDiv
```

For each hit: write down the intended rounding direction, then verify the code matches. Mismatches between comment/NatSpec and code are prime candidates.

## Reporting

State the exact amounts: "Depositing 1,000,001 units and withdrawing yields 1,000,002 units; looped 10,000 times in test, extracted 10,000 units at zero cost beyond gas." Numbers or it didn't happen.
