# QuantEdge Gold EA v1.1 — MQL5 Expert Advisor


QuantEdge Gold EA is an open-source **MetaTrader 5 Expert Advisor for XAUUSD** focused on conservative risk, H4 trend confirmation, M15 execution, ATR-based stop management, and staged profit-taking.

> **Trading profile:** XAUUSD, M15 execution with H4 trend filter, 0.5–1.0% risk per trade, partial exits + trailing stop management.

## Overview

This EA combines:
- **H4 trend confirmation** using EMA and ADX
- **M15 entry logic** using EMA crossover / continuation + RSI confirmation
- **ATR-based volatility filtering** to avoid dead sessions and abnormal spikes
- **ATR-derived stop loss and risk-based lot sizing**
- **Partial exits, breakeven protection, and trailing stops**
- **Daily drawdown guardrails**

The uploaded source is structured as a single-file EA and is documented here as an open-source portfolio project.

## Core features

- **H4 trend filter** (`UseH4TrendFilter`) using EMA and ADX strength
- **M15 execution model** with crossover or trend-continuation entries
- **RSI confirmation** to avoid chasing overbought / oversold extremes
- **ATR volatility gate** to skip low-volatility and spike conditions
- **Risk-based lot sizing** from stop-loss distance and account balance
- **ATR stop loss + RR take profit**
- **Partial exits** at configurable R-multiples
- **Breakeven lock** and **trailing stop** logic
- **Daily drawdown limit**
- **Session filter** for controlled trading windows

## Strategy logic

### 1) Higher-timeframe trend confirmation (H4)
When enabled, the EA checks:
- H4 close relative to the H4 EMA
- H4 ADX strength against `H4_ADX_MinStrength`

This is used to keep M15 entries aligned with broader trend conditions.

### 2) M15 entry engine
The EA evaluates:
- Fast/slow EMA relationship
- EMA crossover **or** trend continuation (`AllowContinuation`)
- RSI confirmation using buy/sell thresholds
- ATR regime checks to avoid dead or chaotic conditions

A trade is opened only if the directional conditions and filters align.

### 3) Risk and trade construction
For each valid signal:
- stop-loss distance is derived from **ATR × `SL_ATR_Multiplier`**
- SL is clamped between `MinSL_Pips` and `MaxSL_Pips`
- take-profit is derived from **RR × stop-loss distance**
- lot size is computed from `RiskPercent`

### 4) Position management
Open positions are managed on every tick:
- **partial exit #1** at `PE_FirstExitRR`
- **partial exit #2** at `PE_SecondExitRR`
- optional **breakeven lock**
- **ATR or fixed-pip trailing stop**

## Repository structure

```text
quantedge-gold-ea/
├─ README.md
├─ LICENSE
├─ CHANGELOG.md
├─ .gitignore
├─ src/
│  └─ QuantEdge_Gold_EA.mq5
├─ docs/
│  ├─ strategy-overview.md
│  ├─ parameters.md
│  ├─ installation.md
│  └─ risk-management.md
├─ media/
├─ reports/
└─ examples/
```

## Installation

1. Copy `src/QuantEdge_Gold_EA.mq5` into your **MetaTrader 5 / MQL5 / Experts** folder.
2. Open MetaEditor and compile the file.
3. Attach the EA to an **XAUUSD M15** chart.
4. Enable **Algo Trading**.
5. Review the input settings in [`docs/parameters.md`](docs/parameters.md) before running it on a demo or live account.

## Documentation

- [Strategy overview](docs/strategy-overview.md)
- [Parameter guide](docs/parameters.md)
- [Risk management notes](docs/risk-management.md)
- [Installation guide](docs/installation.md)

## Suggested GitHub topics

`mql5` `metatrader5` `expert-advisor` `xauusd` `algorithmic-trading` `forex` `trading-bot` `automated-trading`

## Disclaimer

This repository is provided for **educational, research, and development** purposes.  
Algorithmic trading carries significant risk. Backtests and historical performance do not guarantee future results. Validate on demo before using live capital.

