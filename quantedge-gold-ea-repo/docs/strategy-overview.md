# Strategy Overview

## Summary

QuantEdge Gold EA is a conservative single-position XAUUSD strategy built around **H4 trend confirmation** and **M15 entries**. The intent is to participate in directional intraday moves while controlling downside through ATR-based risk sizing, daily drawdown limits, partial exits, and trailing stops.

## Trading model

### Higher-timeframe filter
The H4 filter checks:
- price location relative to an H4 EMA
- H4 ADX strength

This allows the EA to avoid taking M15 entries against the broader directional context.

### Entry layer (M15)
The M15 layer combines:
- fast/slow EMA crossover or continuation
- RSI confirmation
- ATR regime checks

In practice this means the EA looks for trend-following opportunities on M15, but only if volatility is within a usable range and the H4 trend context is supportive.

## Volatility logic
ATR is used in three places:
1. **Entry filter** — blocks dead sessions and abnormal spikes
2. **Stop-loss sizing** — SL is based on ATR and then clamped to a min/max pip range
3. **Trailing stop** — trailing distance can also be ATR-based

## Trade management
The EA supports:
- full TP at a configured RR target
- first partial exit at `PE_FirstExitRR`
- second partial exit at `PE_SecondExitRR`
- optional breakeven lock
- trailing stop after profit activation

## Risk posture
The default configuration suggests a conservative style:
- risk per trade is in the 0.5–1.0% range
- max daily drawdown protection is enabled
- max simultaneous positions defaults to 1

## Version notes
The source header documents a v1.1 bug-fix release that addresses:
- ATR pip conversion for gold
- relaxed session/news-spike logic for easier testing
- expanded entry logic (crossover OR continuation)
- corrected ADX buffer usage
- safer ticket lookup and unified SL/TP/lot handling
