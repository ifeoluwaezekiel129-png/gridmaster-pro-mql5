# Parameters
This file documents the configurable inputs exposed by `QuantEdge_Gold_EA.mq5`.
## GENERAL SETTINGS
| Input | Type | Default | Description |
|---|---|---:|---|
| `RiskPercent` | `double` | `0.75` | Risk % per trade (0.5-1.0) |
| `MaxDailyDrawdownPct` | `double` | `3.0` | Max daily drawdown % before halting |
| `MagicNumber` | `int` | `200001` | EA magic number |
| `EnableAlerts` | `bool` | `true` | Print trade alerts to journal |
| `TradeOnNewBar` | `bool` | `true` | Only process signals on new M15 bar |

## H4 TREND FILTER
| Input | Type | Default | Description |
|---|---|---:|---|
| `UseH4TrendFilter` | `bool` | `true` | Require H4 trend alignment |
| `H4_EMA_Period` | `int` | `50` | H4 EMA period |
| `H4_ADX_Period` | `int` | `14` | H4 ADX period |
| `H4_ADX_MinStrength` | `double` | `20.0` | Min ADX strength (0 = disabled) |

## M15 ENTRY SIGNALS
| Input | Type | Default | Description |
|---|---|---:|---|
| `M15_EMA_Fast` | `int` | `8` | M15 fast EMA period |
| `M15_EMA_Slow` | `int` | `21` | M15 slow EMA period |
| `AllowContinuation` | `bool` | `true` | Allow trend-continuation entries (not just crossover) |
| `M15_RSI_Period` | `int` | `14` | RSI period |
| `M15_RSI_BuyLevel` | `double` | `45.0` | RSI min for buy signal |
| `M15_RSI_SellLevel` | `double` | `55.0` | RSI max for sell signal |
| `M15_RSI_OB` | `double` | `75.0` | RSI overbought — blocks buys |
| `M15_RSI_OS` | `double` | `25.0` | RSI oversold  — blocks sells |
| `M15_ATR_Period` | `int` | `14` | ATR period |
| `M15_ATR_MinPips` | `double` | `3.0` | Min ATR in pips (skip dead sessions) |
| `M15_ATR_MaxPips` | `double` | `150.0` | Max ATR in pips (skip spike sessions) |

## STOP LOSS & TAKE PROFIT
| Input | Type | Default | Description |
|---|---|---:|---|
| `SL_ATR_Multiplier` | `double` | `1.5` | SL = ATR x this |
| `TP_RR_Ratio` | `double` | `2.5` | TP = SL x RR ratio |
| `MinSL_Pips` | `double` | `10.0` | Minimum SL in pips |
| `MaxSL_Pips` | `double` | `200.0` | Maximum SL in pips |

## TRAILING STOP
| Input | Type | Default | Description |
|---|---|---:|---|
| `TS_UseATR` | `bool` | `true` | Use ATR-based trailing distance |
| `TS_ATR_Multiplier` | `double` | `1.8` | Trail = ATR x this |
| `TS_FixedPips` | `double` | `25.0` | Fixed trail pips (if TS_UseATR=false) |
| `TS_ActivateAfterPips` | `double` | `10.0` | Profit in pips before trail activates |
| `TS_LockBreakeven` | `bool` | `true` | Lock SL at breakeven after 1xATR profit |
| `TS_BreakevenBuffer` | `double` | `2.0` | Extra pips above entry for breakeven SL |

## PARTIAL EXIT
| Input | Type | Default | Description |
|---|---|---:|---|
| `PE_Enabled` | `bool` | `true` | Enable staged partial exits |
| `PE_FirstExitPct` | `double` | `40.0` | % of position closed at first target |
| `PE_FirstExitRR` | `double` | `1.0` | First target at 1R profit |
| `PE_SecondExitPct` | `double` | `30.0` | % of position closed at second target |
| `PE_SecondExitRR` | `double` | `1.8` | Second target at 1.8R profit |

## SESSION FILTER
| Input | Type | Default | Description |
|---|---|---:|---|
| `UseSessionFilter` | `bool` | `false` | Enable session filter (disable for backtesting) |
| `Session_StartHour` | `int` | `7` | Session open hour (server time) |
| `Session_EndHour` | `int` | `20` | Session close hour (server time) |
| `AvoidNewsSpikes` | `bool` | `false` | Skip +-5 min around each hour mark |

## POSITION MANAGEMENT
| Input | Type | Default | Description |
|---|---|---:|---|
| `MaxOpenPositions` | `int` | `1` | Max simultaneous positions |

