Strategy: QuantEdge Gold EA v1.1
Platform: MetaTrader 5
Symbol tested: From the screenshot filename it appears this run was on EURUSD (please confirm in your final report)
Test mode: Strategy Tester
Initial deposit: $5,000
History quality: 96%
Bars: 960
Ticks: 1,068,452
Test window visible from equity curve: 2026-05-04 to 2026-05-14
Number of symbols: 1

1) Executive Summary

This backtest shows a profitable short-term result with very low drawdown and high win rate, but it also reveals a major limitation: the test sample is too small to draw strong conclusions about long-term robustness.

Headline outcome
Net Profit: $84.70
Return on $5,000: 1.69%
Profit Factor: 3.21
Total Trades: 11
Win Rate: 90.91%
Max Equity Drawdown: $47.50 (0.94%)
Recovery Factor: 1.78
Sharpe Ratio: 4.18
What this means in plain English

The EA performed well during this short test period:

it made money,
controlled drawdown tightly,
maintained a very high percentage of winning trades,
and produced a smooth upward balance curve overall.

However, because the test only contains 11 trades over a short date range, the result should be treated as promising but not conclusive. The strategy needs more data, longer testing windows, and multiple market regimes before it can be considered validated.

2) Test Configuration Summary

From the screenshots, the EA appears to be configured as a trend-following / filtered entry system with:

H4 trend alignment
M15 execution logic
EMA-based directional filtering
RSI-based confirmation
ATR-based volatility filtering
ATR-based stop loss and trailing stop
staged partial exits
max drawdown halt logic
risk-based position sizing

This is a fairly structured design and the test result suggests the EA is behaving conservatively rather than aggressively.

3) Core Performance Metrics
3.1 Profitability
Metric	Value
Initial Deposit	$5,000.00
Total Net Profit	$84.70
Gross Profit	$122.95
Gross Loss	-$38.25
Profit Factor	3.21
Expected Payoff	$7.70 per trade
AHPR	1.0015 (0.15%)
GHPR	1.0015 (0.15%)
Interpretation
Net Profit

The strategy generated $84.70 over the visible test period, which equals roughly:

5000
84.70
	​

×100≈1.69%

This is a modest but positive return for a short window.

Gross Profit vs Gross Loss
Gross Profit: $122.95
Gross Loss: -$38.25

The EA made about 3.2 times more gross profit than gross loss, which is exactly reflected in the Profit Factor of 3.21.

Profit Factor = 3.21

This is one of the strongest numbers in the report. A profit factor above:

1.0 = profitable
1.5–2.0 = decent
2.0+ = strong
3.0+ = excellent if supported by enough trades

So 3.21 is a very good value on paper, but the number is based on only 11 trades, so it may not hold when tested over a larger sample.

4) Drawdown and Risk Analysis
4.1 Drawdown metrics
Metric	Value
Balance Drawdown Absolute	$0.00
Balance Drawdown Maximal	$38.25 (0.76%)
Balance Drawdown Relative	0.76% ($38.25)
Equity Drawdown Absolute	$18.40
Equity Drawdown Maximal	$47.50 (0.94%)
Equity Drawdown Relative	0.94% ($47.50)
Interpretation

This is one of the best parts of the report.

Max equity drawdown under 1%

A 0.94% maximum equity drawdown is extremely low. That means:

the EA did not experience deep floating losses
open positions stayed relatively controlled
the strategy likely used tight exposure and/or good exit logic
Why this matters

For an EA, low drawdown is often more important than raw profit, because it determines:

whether the strategy is psychologically tradable
whether it can survive poor market periods
whether it can scale safely
Caution

A low drawdown over only 11 trades is encouraging, but not yet proof of safety. The system may simply not have encountered a difficult market regime in this short period.

5) Trade Statistics
5.1 Trade distribution
Metric	Value
Total Trades	11
Total Deals	18
Profit Trades	10 (90.91%)
Loss Trades	1 (9.09%)
Short Trades	11 (90.91%)
Long Trades	0 (0.00%)
Interpretation

This section reveals one of the most important findings in the entire test.

6) Critical Finding: The EA only traded one direction

The report shows:

Short trades: 11
Long trades: 0

That means the EA only opened sell positions during this test.

Why this matters

This is not automatically a problem, but it raises questions:

Possible explanations
Market conditions during the test strongly favored sells
If the tested symbol was trending downward during the test period, the H4 trend filter may simply have blocked buys.
Buy-side logic is too restrictive
Your conditions for long entries may be harder to satisfy than sell entries.
There may be a directional bias in the strategy design
Some combinations of EMA trend + RSI thresholds + continuation logic can accidentally produce more sells than buys.
A bug or filter conflict may be suppressing long trades
For example:
buy threshold too strict,
trend filter only passing shorts,
ATR filter rejecting long setups,
crossover logic not triggering in long conditions.
7) Why this directional bias is important

A professional validation report should highlight this clearly:

Risk of one-sided test performance

If the EA only profits from one side of the market in a short test, then the result may be:

market-regime dependent
not representative of the strategy’s full behavior
vulnerable when the market reverses structure
Recommendation

You should run separate diagnostics to answer:

Can the EA take both buys and sells under normal conditions?
Are buy signals actually being generated?
Is H4 trend alignment preventing most long trades?
Are RSI thresholds for longs too strict compared with shorts?

This is one of the first things I would investigate before live deployment.

8) Win/Loss Structure
8.1 Trade quality
Metric	Value
Largest profit trade	$20.88
Largest loss trade	-$38.25
Average profit trade	$12.29
Average loss trade	-$38.25
Interpretation

This tells us a lot about the payoff structure.

Positive side
The average winning trade is healthy relative to the total trade count.
10 winning trades out of 11 means the EA was very accurate during this test window.
Negative side
The largest loss trade (-$38.25) is about 3.1x the average winning trade ($12.29).

That means the strategy relies on high win rate to stay profitable.
This is not inherently bad, but it means:

The system is vulnerable if win rate drops

If the win rate falls from 90.91% to something like 60–65%, the strategy’s performance may deteriorate quickly because the losing trade is much larger than the average winner.

In other words:

The system currently appears to be:

high accuracy
modest average winner
one larger loser

That’s acceptable if the win rate stays consistently high across many conditions.
But it becomes dangerous if performance degrades in volatile or sideways markets.

9) Consecutive Wins and Losses
Metric	Value
Maximum consecutive wins ($)	5 wins ($69.23)
Maximum consecutive losses ($)	1 loss (-$38.25)
Average consecutive wins	5
Consecutive losses	1
Interpretation

This confirms the strategy had a very favorable run:

it stacked winning trades consistently,
and only encountered one loss in the sample.

Again, good for a short report — but not enough to conclude long-term consistency.

10) Equity Curve Analysis

From the equity graph:

Observations
The balance curve trends upward overall
final balance rises from roughly $5,000 to about $5,085.
The equity curve fluctuates moderately around balance
floating drawdown exists, but remains controlled.
There is one notable dip mid-test
likely corresponding to the single losing trade or a temporary adverse move before recovery.
The strategy recovered after the drawdown
this is a positive sign for trade management and overall resilience during the short test.
The ending section of the curve is stable and positive
suggesting the system finished the test in control rather than by one lucky spike.