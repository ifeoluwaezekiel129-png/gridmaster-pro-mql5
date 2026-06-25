# Risk Management Notes

## Core protections in the EA
The source exposes several risk controls:

- **`RiskPercent`** — risk-based lot sizing from stop-loss distance
- **`MaxDailyDrawdownPct`** — daily drawdown halt threshold
- **`MaxOpenPositions`** — caps simultaneous exposure
- **`MinSL_Pips` / `MaxSL_Pips`** — prevents unreasonable SL sizing
- **partial exits** — de-risk positions as they move in favour
- **breakeven + trailing** — protect open profits

## Practical starting rules
If you are testing this EA on gold:
- keep `RiskPercent` between **0.5% and 1.0%**
- leave `MaxOpenPositions = 1` unless you intentionally redesign exposure
- confirm ATR-based SL distances are realistic for your broker's XAUUSD pricing
- test with session filter both ON and OFF to understand trade frequency

## What to monitor in backtests
When validating the system, track:
- max drawdown
- profit factor
- average R per trade
- trade count per month
- sensitivity to H4 ADX threshold
- sensitivity to ATR min/max filters
- behaviour during news-heavy sessions

## Open-source publishing note
If you publish this publicly, avoid presenting the EA as a guaranteed profit system. A more credible README is one that explains:
- what the strategy is trying to do
- what risk controls exist
- what still needs testing
