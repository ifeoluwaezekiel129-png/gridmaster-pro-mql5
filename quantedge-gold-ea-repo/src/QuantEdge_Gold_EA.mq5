//+------------------------------------------------------------------+
//|                                            QuantEdge_Gold_EA.mq5  |
//|              Conservative Trailing Stop + Partial Exit EA          |
//|              Optimized for XAUUSD | M15 Entry / H4 Trend Filter   |
//|              Risk: 0.5-1% per trade  |  v1.1 (bug-fix release)    |
//+------------------------------------------------------------------+
//  FIXES vs v1.0:
//  [1] ATR pip conversion corrected for Gold (_Point-based, not *10)
//  [2] Session filter relaxed — AvoidNewsSpikes narrowed to ±5 min,
//      UseSessionFilter defaults OFF for easy backtesting
//  [3] Entry expanded: crossover OR trend-continuation (AllowContinuation)
//  [4] H4 ADX buffer fixed: buffer 2 = ADX main (not buffer 0 = +DI)
//  [5] Position ticket lookup via PositionSelect (not trade.ResultOrder)
//  [6] SL/TP/lot calculation unified using PipSize helper
//+------------------------------------------------------------------+
#property copyright   "QuantEdge Gold EA v1.1"
#property link        ""
#property version     "1.10"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>

CTrade        trade;
CPositionInfo posInfo;

//+------------------------------------------------------------------+
//| GENERAL SETTINGS                                                   |
//+------------------------------------------------------------------+
input group "=== GENERAL SETTINGS ==="
input double  RiskPercent           = 0.75;   // Risk % per trade (0.5-1.0)
input double  MaxDailyDrawdownPct   = 3.0;    // Max daily drawdown % before halting
input int     MagicNumber           = 200001; // EA magic number
input bool    EnableAlerts          = true;   // Print trade alerts to journal
input bool    TradeOnNewBar         = true;   // Only process signals on new M15 bar

//+------------------------------------------------------------------+
//| H4 TREND FILTER                                                    |
//+------------------------------------------------------------------+
input group "=== H4 TREND FILTER ==="
input bool    UseH4TrendFilter      = true;   // Require H4 trend alignment
input int     H4_EMA_Period         = 50;     // H4 EMA period
input int     H4_ADX_Period         = 14;     // H4 ADX period
input double  H4_ADX_MinStrength    = 20.0;   // Min ADX strength (0 = disabled)

//+------------------------------------------------------------------+
//| M15 ENTRY SETTINGS                                                 |
//+------------------------------------------------------------------+
input group "=== M15 ENTRY SIGNALS ==="
input int     M15_EMA_Fast          = 8;      // M15 fast EMA period
input int     M15_EMA_Slow          = 21;     // M15 slow EMA period
input bool    AllowContinuation     = true;   // Allow trend-continuation entries (not just crossover)
input int     M15_RSI_Period        = 14;     // RSI period
input double  M15_RSI_BuyLevel      = 45.0;   // RSI min for buy signal
input double  M15_RSI_SellLevel     = 55.0;   // RSI max for sell signal
input double  M15_RSI_OB            = 75.0;   // RSI overbought — blocks buys
input double  M15_RSI_OS            = 25.0;   // RSI oversold  — blocks sells
input int     M15_ATR_Period        = 14;     // ATR period
input double  M15_ATR_MinPips       = 3.0;    // Min ATR in pips (skip dead sessions)
input double  M15_ATR_MaxPips       = 150.0;  // Max ATR in pips (skip spike sessions)

//+------------------------------------------------------------------+
//| STOP LOSS & TAKE PROFIT                                            |
//+------------------------------------------------------------------+
input group "=== STOP LOSS & TAKE PROFIT ==="
input double  SL_ATR_Multiplier     = 1.5;    // SL = ATR x this
input double  TP_RR_Ratio           = 2.5;    // TP = SL x RR ratio
input double  MinSL_Pips            = 10.0;   // Minimum SL in pips
input double  MaxSL_Pips            = 200.0;  // Maximum SL in pips

//+------------------------------------------------------------------+
//| TRAILING STOP SETTINGS                                             |
//+------------------------------------------------------------------+
input group "=== TRAILING STOP ==="
input bool    TS_UseATR             = true;   // Use ATR-based trailing distance
input double  TS_ATR_Multiplier     = 1.8;    // Trail = ATR x this
input double  TS_FixedPips          = 25.0;   // Fixed trail pips (if TS_UseATR=false)
input double  TS_ActivateAfterPips  = 10.0;   // Profit in pips before trail activates
input bool    TS_LockBreakeven      = true;   // Lock SL at breakeven after 1xATR profit
input double  TS_BreakevenBuffer    = 2.0;    // Extra pips above entry for breakeven SL

//+------------------------------------------------------------------+
//| PARTIAL EXIT SETTINGS                                              |
//+------------------------------------------------------------------+
input group "=== PARTIAL EXIT ==="
input bool    PE_Enabled            = true;   // Enable staged partial exits
input double  PE_FirstExitPct       = 40.0;   // % of position closed at first target
input double  PE_FirstExitRR        = 1.0;    // First target at 1R profit
input double  PE_SecondExitPct      = 30.0;   // % of position closed at second target
input double  PE_SecondExitRR       = 1.8;    // Second target at 1.8R profit
// Remaining ~30% trails to full TP (2.5R)

//+------------------------------------------------------------------+
//| TRADING SESSION FILTER                                             |
//+------------------------------------------------------------------+
input group "=== SESSION FILTER ==="
input bool    UseSessionFilter      = false;  // Enable session filter (disable for backtesting)
input int     Session_StartHour     = 7;      // Session open hour (server time)
input int     Session_EndHour       = 20;     // Session close hour (server time)
input bool    AvoidNewsSpikes       = false;  // Skip +-5 min around each hour mark

//+------------------------------------------------------------------+
//| POSITION MANAGEMENT                                                |
//+------------------------------------------------------------------+
input group "=== POSITION MANAGEMENT ==="
input int     MaxOpenPositions      = 1;      // Max simultaneous positions

//+------------------------------------------------------------------+
//| GLOBALS                                                            |
//+------------------------------------------------------------------+
int      h_ATR_M15, h_EMA_Fast_M15, h_EMA_Slow_M15, h_RSI_M15;
int      h_EMA_H4, h_ADX_H4;

datetime lastBarTime     = 0;
double   dayStartBalance = 0;
datetime dayStartTime    = 0;
double   PipSize         = 0.01; // resolved in OnInit

struct PartialExitState
{
   ulong  ticket;
   bool   firstExitDone;
   bool   secondExitDone;
   bool   breakevenSet;
   double openPrice;
   double initialLot;
   double sl_distance;   // price units
};
PartialExitState peStates[];

//+------------------------------------------------------------------+
//| OnInit                                                             |
//+------------------------------------------------------------------+
int OnInit()
{
   // FIX [1][6]: determine pip size from symbol digits
   // Gold (XAUUSD): _Digits=2, _Point=0.01  => pip = 0.01 = _Point
   // Forex 5-digit: _Digits=5, _Point=0.00001 => pip = 0.0001 = _Point*10
   PipSize = (_Digits == 3 || _Digits == 5) ? _Point * 10.0 : _Point;

   trade.SetExpertMagicNumber(MagicNumber);

   h_ATR_M15      = iATR(_Symbol, PERIOD_M15, M15_ATR_Period);
   h_EMA_Fast_M15 = iMA (_Symbol, PERIOD_M15, M15_EMA_Fast, 0, MODE_EMA, PRICE_CLOSE);
   h_EMA_Slow_M15 = iMA (_Symbol, PERIOD_M15, M15_EMA_Slow, 0, MODE_EMA, PRICE_CLOSE);
   h_RSI_M15      = iRSI(_Symbol, PERIOD_M15, M15_RSI_Period, PRICE_CLOSE);
   h_EMA_H4       = iMA (_Symbol, PERIOD_H4,  H4_EMA_Period,  0, MODE_EMA, PRICE_CLOSE);
   h_ADX_H4       = iADX(_Symbol, PERIOD_H4,  H4_ADX_Period);

   if(h_ATR_M15 == INVALID_HANDLE || h_EMA_Fast_M15 == INVALID_HANDLE ||
      h_EMA_Slow_M15 == INVALID_HANDLE || h_RSI_M15 == INVALID_HANDLE ||
      h_EMA_H4 == INVALID_HANDLE || h_ADX_H4 == INVALID_HANDLE)
   {
      Print("ERROR: Indicator handle creation failed.");
      return INIT_FAILED;
   }

   dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   dayStartTime    = TimeCurrent();
   ArrayResize(peStates, 0);

   Print("QuantEdge Gold EA v1.1 | Symbol=", _Symbol,
         " Digits=", _Digits, " PipSize=", PipSize,
         " Risk=", RiskPercent, "% Magic=", MagicNumber);
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| OnDeinit                                                           |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   int h[] = { h_ATR_M15, h_EMA_Fast_M15, h_EMA_Slow_M15,
               h_RSI_M15, h_EMA_H4, h_ADX_H4 };
   for(int i = 0; i < ArraySize(h); i++)
      if(h[i] != INVALID_HANDLE) IndicatorRelease(h[i]);
}

//+------------------------------------------------------------------+
//| OnTick                                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   ResetDayIfNeeded();

   // Daily drawdown guard
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   if(dayStartBalance > 0)
   {
      double ddPct = (dayStartBalance - balance) / dayStartBalance * 100.0;
      if(ddPct >= MaxDailyDrawdownPct)
      {
         static datetime lastMsg = 0;
         if(TimeCurrent() - lastMsg > 3600)
         { Print("Daily DD limit hit (", DoubleToString(ddPct,2), "%). Halted."); lastMsg = TimeCurrent(); }
         return;
      }
   }

   // New M15 bar gate
   datetime barTime  = iTime(_Symbol, PERIOD_M15, 0);
   bool     isNewBar = (barTime != lastBarTime);
   if(isNewBar) lastBarTime = barTime;

   // Position management — every tick
   ManageOpenPositions();

   // Entry check — new bar only (or every tick if TradeOnNewBar=false)
   if(!TradeOnNewBar || isNewBar)
      if(IsSessionAllowed() && CountOurPositions() < MaxOpenPositions)
         CheckEntrySignals();
}

//+------------------------------------------------------------------+
//| Helpers                                                            |
//+------------------------------------------------------------------+
void ResetDayIfNeeded()
{
   MqlDateTime n, p;
   TimeToStruct(TimeCurrent(), n);
   TimeToStruct(dayStartTime, p);
   if(n.day != p.day || n.mon != p.mon)
   {
      dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      dayStartTime    = TimeCurrent();
   }
}

bool IsSessionAllowed()
{
   if(!UseSessionFilter) return true;
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.hour < Session_StartHour || dt.hour >= Session_EndHour) return false;
   // FIX [2]: narrow spike window from 15 min to 5 min
   if(AvoidNewsSpikes && (dt.min < 5 || dt.min > 55)) return false;
   return true;
}

int CountOurPositions()
{
   int c = 0;
   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Symbol() == _Symbol && posInfo.Magic() == MagicNumber) c++;
   }
   return c;
}

double Buf(int handle, int buffer, int shift)
{
   double arr[];
   ArraySetAsSeries(arr, true);
   if(CopyBuffer(handle, buffer, shift, 1, arr) < 1) return EMPTY_VALUE;
   return arr[0];
}

double PipsToPrice(double pips) { return pips * PipSize; }
double PriceToPips(double price){ return price / PipSize; }

double CalcLot(double slPriceDistance)
{
   if(slPriceDistance <= 0) return SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double tickVal  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double riskAmt  = AccountInfoDouble(ACCOUNT_BALANCE) * RiskPercent / 100.0;
   double slDollar = (slPriceDistance / tickSize) * tickVal;
   if(slDollar <= 0) return SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double lots    = riskAmt / slDollar;
   double minLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   lots = MathFloor(lots / lotStep) * lotStep;
   return MathMax(minLot, MathMin(maxLot, lots));
}

//+------------------------------------------------------------------+
//| FIX [5]: Find ticket of the position we just opened               |
//+------------------------------------------------------------------+
ulong FindNewPositionTicket(ENUM_POSITION_TYPE posType)
{
   ulong  bestTicket = 0;
   datetime bestTime = 0;
   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Symbol()       != _Symbol)     continue;
      if(posInfo.Magic()        != MagicNumber) continue;
      if(posInfo.PositionType() != posType)     continue;
      // Pick the most recently opened one
      datetime t = (datetime)posInfo.Time();
      if(t >= bestTime) { bestTime = t; bestTicket = posInfo.Ticket(); }
   }
   return bestTicket;
}

void RegisterPEState(ulong ticket, double openPrice, double slDist, double lot)
{
   if(ticket == 0) return;
   int idx = ArraySize(peStates);
   ArrayResize(peStates, idx + 1);
   peStates[idx].ticket         = ticket;
   peStates[idx].firstExitDone  = false;
   peStates[idx].secondExitDone = false;
   peStates[idx].breakevenSet   = false;
   peStates[idx].openPrice      = openPrice;
   peStates[idx].initialLot     = lot;
   peStates[idx].sl_distance    = slDist;
}

int FindPEState(ulong ticket)
{
   for(int i = 0; i < ArraySize(peStates); i++)
      if(peStates[i].ticket == ticket) return i;
   return -1;
}

//+------------------------------------------------------------------+
//| CHECK ENTRY SIGNALS                                                |
//+------------------------------------------------------------------+
void CheckEntrySignals()
{
   double emaFast     = Buf(h_EMA_Fast_M15, 0, 1);
   double emaSlow     = Buf(h_EMA_Slow_M15, 0, 1);
   double emaFastPrev = Buf(h_EMA_Fast_M15, 0, 2);
   double emaSlowPrev = Buf(h_EMA_Slow_M15, 0, 2);
   double rsi         = Buf(h_RSI_M15,      0, 1);
   double atr         = Buf(h_ATR_M15,      0, 1);

   if(emaFast == EMPTY_VALUE || emaSlow == EMPTY_VALUE ||
      rsi == EMPTY_VALUE || atr == EMPTY_VALUE || atr <= 0) return;

   // FIX [1]: ATR volatility filter using corrected pip conversion
   double atrPips = PriceToPips(atr);
   if(atrPips < M15_ATR_MinPips || atrPips > M15_ATR_MaxPips)
   {
      // Uncomment to debug ATR blocks:
      // Print("ATR filter: ", DoubleToString(atrPips,1), " pips blocked");
      return;
   }

   // FIX [3]: crossover OR continuation
   bool bullCross = (emaFast > emaSlow && emaFastPrev <= emaSlowPrev);
   bool bearCross = (emaFast < emaSlow && emaFastPrev >= emaSlowPrev);
   bool bullTrend = (emaFast > emaSlow);
   bool bearTrend = (emaFast < emaSlow);

   bool buySignal  = bullCross || (AllowContinuation && bullTrend);
   bool sellSignal = bearCross || (AllowContinuation && bearTrend);

   // RSI confirmation
   buySignal  = buySignal  && (rsi > M15_RSI_BuyLevel  && rsi < M15_RSI_OB);
   sellSignal = sellSignal && (rsi < M15_RSI_SellLevel && rsi > M15_RSI_OS);

   if(!buySignal && !sellSignal) return;

   // FIX [4]: H4 ADX — buffer 2 is the ADX main line in MT5
   //   iADX buffers: 0=+DI  1=-DI  2=ADX
   bool h4BullOk = true, h4BearOk = true;
   if(UseH4TrendFilter)
   {
      double h4EMA   = Buf(h_EMA_H4, 0, 1);
      double h4ADX   = Buf(h_ADX_H4, 2, 1);   // was 0 (+DI) in v1.0 — now fixed
      double h4Close = iClose(_Symbol, PERIOD_H4, 1);
      if(h4EMA == EMPTY_VALUE || h4ADX == EMPTY_VALUE || h4Close == 0) return;

      bool trendStrong = (H4_ADX_MinStrength <= 0 || h4ADX >= H4_ADX_MinStrength);
      h4BullOk = (h4Close > h4EMA) && trendStrong;
      h4BearOk = (h4Close < h4EMA) && trendStrong;
   }

   buySignal  = buySignal  && h4BullOk;
   sellSignal = sellSignal && h4BearOk;

   if(!buySignal && !sellSignal) return;

   // FIX [6]: SL/TP in price units via PipSize
   double slDist = atr * SL_ATR_Multiplier;
   slDist = MathMax(PipsToPrice(MinSL_Pips), MathMin(PipsToPrice(MaxSL_Pips), slDist));
   double tpDist = slDist * TP_RR_Ratio;
   double lot    = CalcLot(slDist);
   int    digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   double ask    = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid    = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   if(buySignal)
   {
      double sl = NormalizeDouble(ask - slDist, digits);
      double tp = NormalizeDouble(ask + tpDist, digits);
      trade.SetExpertMagicNumber(MagicNumber);
      if(trade.Buy(lot, _Symbol, ask, sl, tp, "QG-Buy"))
      {
         if(EnableAlerts)
            Print("BUY | lot=", lot, " sl=", sl, " tp=", tp,
                  " slPips=", DoubleToString(PriceToPips(slDist),1),
                  " atrPips=", DoubleToString(atrPips,1));
         // FIX [5]: resolve ticket from open positions
         ulong ticket = FindNewPositionTicket(POSITION_TYPE_BUY);
         RegisterPEState(ticket, ask, slDist, lot);
      }
      else
         Print("BUY FAILED: ", trade.ResultRetcodeDescription(),
               " retcode=", trade.ResultRetcode());
   }
   else if(sellSignal)
   {
      double sl = NormalizeDouble(bid + slDist, digits);
      double tp = NormalizeDouble(bid - tpDist, digits);
      trade.SetExpertMagicNumber(MagicNumber);
      if(trade.Sell(lot, _Symbol, bid, sl, tp, "QG-Sell"))
      {
         if(EnableAlerts)
            Print("SELL | lot=", lot, " sl=", sl, " tp=", tp,
                  " slPips=", DoubleToString(PriceToPips(slDist),1),
                  " atrPips=", DoubleToString(atrPips,1));
         ulong ticket = FindNewPositionTicket(POSITION_TYPE_SELL);
         RegisterPEState(ticket, bid, slDist, lot);
      }
      else
         Print("SELL FAILED: ", trade.ResultRetcodeDescription(),
               " retcode=", trade.ResultRetcode());
   }
}

//+------------------------------------------------------------------+
//| MANAGE OPEN POSITIONS (every tick)                                 |
//+------------------------------------------------------------------+
void ManageOpenPositions()
{
   double atr = Buf(h_ATR_M15, 0, 1);
   if(atr <= 0 || atr == EMPTY_VALUE) return;

   double trailDist    = TS_UseATR ? atr * TS_ATR_Multiplier : PipsToPrice(TS_FixedPips);
   double activateDist = PipsToPrice(TS_ActivateAfterPips);
   double bbBuffer     = PipsToPrice(TS_BreakevenBuffer);
   int    digits       = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Symbol() != _Symbol)     continue;
      if(posInfo.Magic()  != MagicNumber) continue;

      ulong  ticket    = posInfo.Ticket();
      double curPrice  = posInfo.PriceCurrent();
      double openPrice = posInfo.PriceOpen();
      double curSL     = posInfo.StopLoss();
      double curTP     = posInfo.TakeProfit();
      double curLot    = posInfo.Volume();
      bool   isBuy     = (posInfo.PositionType() == POSITION_TYPE_BUY);
      double minLot    = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double lotStep   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

      int peIdx = FindPEState(ticket);

      //--- PARTIAL EXITS ---
      if(PE_Enabled && peIdx >= 0)
      {
         double slDist = peStates[peIdx].sl_distance;

         // First exit: 40% at 1R
         if(!peStates[peIdx].firstExitDone)
         {
            double target = slDist * PE_FirstExitRR;
            bool hit = isBuy ? curPrice >= openPrice + target
                             : curPrice <= openPrice - target;
            if(hit)
            {
               double exitLot = MathFloor(peStates[peIdx].initialLot
                                * PE_FirstExitPct / 100.0 / lotStep) * lotStep;
               if(exitLot >= minLot && curLot - exitLot >= minLot)
               {
                  if(trade.PositionClosePartial(ticket, exitLot))
                  {
                     peStates[peIdx].firstExitDone = true;
                     if(EnableAlerts) Print("PE1 (", PE_FirstExitPct, "%) | lot=", exitLot);
                  }
               }
               else peStates[peIdx].firstExitDone = true;
            }
         }

         // Second exit: 30% at 1.8R
         if(peStates[peIdx].firstExitDone && !peStates[peIdx].secondExitDone)
         {
            double target = slDist * PE_SecondExitRR;
            bool hit = isBuy ? curPrice >= openPrice + target
                             : curPrice <= openPrice - target;
            if(hit)
            {
               double exitLot = MathFloor(peStates[peIdx].initialLot
                                * PE_SecondExitPct / 100.0 / lotStep) * lotStep;
               if(exitLot >= minLot && curLot - exitLot >= minLot)
               {
                  if(trade.PositionClosePartial(ticket, exitLot))
                  {
                     peStates[peIdx].secondExitDone = true;
                     if(EnableAlerts) Print("PE2 (", PE_SecondExitPct, "%) | lot=", exitLot);
                  }
               }
               else peStates[peIdx].secondExitDone = true;
            }
         }

         // Breakeven lock at 1x ATR
         if(TS_LockBreakeven && !peStates[peIdx].breakevenSet)
         {
            bool beTrig = isBuy ? curPrice >= openPrice + atr
                                : curPrice <= openPrice - atr;
            if(beTrig)
            {
               double beSL    = NormalizeDouble(isBuy ? openPrice + bbBuffer
                                                      : openPrice - bbBuffer, digits);
               bool needsMove = isBuy ? beSL > curSL + _Point
                                      : (curSL == 0 || beSL < curSL - _Point);
               if(needsMove && trade.PositionModify(ticket, beSL, curTP))
               {
                  peStates[peIdx].breakevenSet = true;
                  if(EnableAlerts) Print("BE locked | sl=", beSL);
               }
            }
         }
      }

      //--- TRAILING STOP ---
      bool trailActive = isBuy ? curPrice >= openPrice + activateDist
                               : curPrice <= openPrice - activateDist;
      if(!trailActive) continue;

      double newSL    = 0;
      bool   doModify = false;
      if(isBuy)
      {
         newSL    = NormalizeDouble(curPrice - trailDist, digits);
         doModify = newSL > curSL + _Point;
      }
      else
      {
         newSL    = NormalizeDouble(curPrice + trailDist, digits);
         doModify = (curSL == 0 || newSL < curSL - _Point);
      }
      if(doModify) trade.PositionModify(ticket, newSL, curTP);
   }

   CleanupPEStates();
}

//+------------------------------------------------------------------+
//| Remove closed positions from PE tracking array                     |
//+------------------------------------------------------------------+
void CleanupPEStates()
{
   for(int i = ArraySize(peStates)-1; i >= 0; i--)
   {
      bool alive = false;
      for(int j = PositionsTotal()-1; j >= 0; j--)
      {
         if(!posInfo.SelectByIndex(j)) continue;
         if(posInfo.Ticket() == peStates[i].ticket) { alive = true; break; }
      }
      if(!alive)
      {
         for(int k = i; k < ArraySize(peStates)-1; k++) peStates[k] = peStates[k+1];
         ArrayResize(peStates, ArraySize(peStates)-1);
      }
   }
}

//+------------------------------------------------------------------+
//| OnTradeTransaction                                                 |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                        const MqlTradeRequest&     request,
                        const MqlTradeResult&      result)
{
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD) return;
   if(!HistoryDealSelect(trans.deal)) return;
   if(HistoryDealGetInteger(trans.deal, DEAL_MAGIC) != MagicNumber)    return;
   if(HistoryDealGetInteger(trans.deal, DEAL_ENTRY) != DEAL_ENTRY_OUT) return;

   double profit = HistoryDealGetDouble(trans.deal, DEAL_PROFIT)
                 + HistoryDealGetDouble(trans.deal, DEAL_SWAP)
                 + HistoryDealGetDouble(trans.deal, DEAL_COMMISSION);

   if(EnableAlerts)
      Print("Closed | P&L=", DoubleToString(profit,2),
            " Balance=", DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2));
}
//+------------------------------------------------------------------+