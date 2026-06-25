# Installation Guide

## 1) Add the EA to MetaTrader 5
- Open MetaTrader 5
- Go to **File → Open Data Folder**
- Open `MQL5/Experts`
- Copy `QuantEdge_Gold_EA.mq5` into that folder

## 2) Compile in MetaEditor
- Open **MetaEditor**
- Locate `QuantEdge_Gold_EA.mq5`
- Press **Compile**
- Fix any compile errors before continuing

## 3) Attach to a chart
Recommended starting chart:
- **Symbol:** XAUUSD
- **Execution timeframe:** M15
- **Trend filter timeframe:** H4 (internal to the EA)

## 4) Enable Algo Trading
- Turn on **Algo Trading** in MT5
- In EA properties, allow live trading if you intend to test it live

## 5) Configure inputs
Review:
- risk settings
- H4 trend filter settings
- ATR stop settings
- partial exit settings
- session filter settings

## 6) Validate on demo first
Before going live:
- run Strategy Tester passes on XAUUSD
- test multiple date ranges
- validate drawdown and trailing behaviour
- confirm broker spread / execution quality is acceptable
