//+------------------------------------------------------------------+
//|                               EMA_Crossover_RSI_ADX_Scalper.mq5 |
//|                                    Professional MQL5 Expert      |
//|                                     Momentum Scalping Strategy   |
//+------------------------------------------------------------------+
#property copyright "EMA Crossover RSI ADX Scalper"
#property link      ""
#property version   "1.00"
#property strict

#include <Trade\Trade.mqh>

//--- Input Parameters grouped logically
input group "════════ EMA Settings ════════"
input int                  FastEMA_Period        = 9;              // Fast EMA Period
input int                  SlowEMA_Period        = 21;             // Slow EMA Period

input group "════════ RSI Settings ════════"
input int                  RSI_Period            = 14;             // RSI Period
input double               RSI_Overbought        = 80.0;           // RSI Overbought Level (70-80)
input double               RSI_Oversold          = 20.0;           // RSI Oversold Level (20-30)

input group "════════ ADX Settings ════════"
input int                  ADX_Period            = 14;             // ADX Period
input double               ADX_Threshold         = 25.0;           // ADX Minimum Threshold

input group "════════ Higher Timeframe Filter ════════"
input ENUM_TIMEFRAMES      HigherTimeframe       = PERIOD_H1;      // Higher Timeframe for Bias

input group "════════ Candle Confluence Filter ════════"
input bool                 UseCandleConfluence   = false;          // Use Pinbar/Engulfing Filter

input group "════════ Stop Loss Settings ════════"
enum SL_MODE { ATR_BASED, SWING_BASED };
input SL_MODE              SL_Mode               = ATR_BASED;      // Stop Loss Mode
input int                  ATR_Period            = 14;             // ATR Period (for ATR mode)
input double               ATR_Multiplier        = 0.8;            // ATR Multiplier (for ATR mode)
input int                  SwingLookback         = 5;              // Swing Lookback Bars (for Swing mode)

input group "════════ Take Profit Settings ════════"
input double               RR_Ratio              = 1.8;            // Risk-Reward Ratio

input group "════════ Trailing Stop ════════"
input bool                 UseTrailing           = false;          // Use Trailing Stop with Fast EMA

input group "════════ Money Management ════════"
enum LOT_MODE { FIXED_LOT, RISK_PERCENT };
input LOT_MODE             LotMode               = FIXED_LOT;      // Lot Sizing Mode
input double               FixedLot              = 0.01;           // Fixed Lot Size
input double               RiskPercent           = 1.0;            // Risk % of Balance (if Risk mode)

input group "════════ Trade Filters ════════"
input int                  MaxSpread             = 30;             // Maximum Spread (points)
input int                  StartHour             = 0;              // Trading Start Hour (0-23)
input int                  EndHour               = 23;             // Trading End Hour (0-23)

input group "════════ EA Settings ════════"
input int                  MagicNumber           = 234567;         // Magic Number
input string               TradeComment          = "EMA_RSI_ADX";  // Trade Comment
input int                  Slippage              = 10;             // Slippage (points)

//--- Global Variables
CTrade trade;

// Indicator handles
int handleFastEMA;
int handleSlowEMA;
int handleFastEMA_HTF;
int handleSlowEMA_HTF;
int handleRSI;
int handleADX;
int handleATR;

// Indicator buffers
double FastEMA[];
double SlowEMA[];
double FastEMA_HTF[];
double SlowEMA_HTF[];
double RSI[];
double ADX[];
double ATR[];

// Previous values for crossover detection
double prevFastEMA = 0.0;
double prevSlowEMA = 0.0;
double prevADX = 0.0;

// Trade tracking
bool tradedThisBar = false;
datetime lastBarTime = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    //--- Set array as series
    ArraySetAsSeries(FastEMA, true);
    ArraySetAsSeries(SlowEMA, true);
    ArraySetAsSeries(FastEMA_HTF, true);
    ArraySetAsSeries(SlowEMA_HTF, true);
    ArraySetAsSeries(RSI, true);
    ArraySetAsSeries(ADX, true);
    ArraySetAsSeries(ATR, true);

    //--- Initialize CTrade
    trade.SetExpertMagicNumber(MagicNumber);
    trade.SetDeviationInPoints(Slippage);
    trade.SetTypeFilling(ORDER_FILLING_FOK);
    trade.SetAsyncMode(false);

    //--- Create indicator handles for current timeframe
    handleFastEMA = iMA(_Symbol, PERIOD_CURRENT, FastEMA_Period, 0, MODE_EMA, PRICE_CLOSE);
    handleSlowEMA = iMA(_Symbol, PERIOD_CURRENT, SlowEMA_Period, 0, MODE_EMA, PRICE_CLOSE);
    handleRSI = iRSI(_Symbol, PERIOD_CURRENT, RSI_Period, PRICE_CLOSE);
    handleADX = iADX(_Symbol, PERIOD_CURRENT, ADX_Period);
    handleATR = iATR(_Symbol, PERIOD_CURRENT, ATR_Period);

    //--- Create indicator handles for higher timeframe
    handleFastEMA_HTF = iMA(_Symbol, HigherTimeframe, FastEMA_Period, 0, MODE_EMA, PRICE_CLOSE);
    handleSlowEMA_HTF = iMA(_Symbol, HigherTimeframe, SlowEMA_Period, 0, MODE_EMA, PRICE_CLOSE);

    //--- Check if all handles are valid
    if(handleFastEMA == INVALID_HANDLE || handleSlowEMA == INVALID_HANDLE ||
       handleRSI == INVALID_HANDLE || handleADX == INVALID_HANDLE || handleATR == INVALID_HANDLE ||
       handleFastEMA_HTF == INVALID_HANDLE || handleSlowEMA_HTF == INVALID_HANDLE)
    {
        Print("Error creating indicator handles!");
        return(INIT_FAILED);
    }

    Print("EA Initialized Successfully - EMA Crossover RSI ADX Scalper");
    Print("Working Timeframe: ", EnumToString(PERIOD_CURRENT), " | Higher TF Filter: ", EnumToString(HigherTimeframe));

    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    //--- Release indicator handles
    if(handleFastEMA != INVALID_HANDLE) IndicatorRelease(handleFastEMA);
    if(handleSlowEMA != INVALID_HANDLE) IndicatorRelease(handleSlowEMA);
    if(handleFastEMA_HTF != INVALID_HANDLE) IndicatorRelease(handleFastEMA_HTF);
    if(handleSlowEMA_HTF != INVALID_HANDLE) IndicatorRelease(handleSlowEMA_HTF);
    if(handleRSI != INVALID_HANDLE) IndicatorRelease(handleRSI);
    if(handleADX != INVALID_HANDLE) IndicatorRelease(handleADX);
    if(handleATR != INVALID_HANDLE) IndicatorRelease(handleATR);

    //--- Clear chart comment
    Comment("");

    Print("EA Deinitialized - Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    //--- Check for new bar
    datetime currentBarTime = iTime(_Symbol, PERIOD_CURRENT, 0);
    if(currentBarTime == lastBarTime)
    {
        //--- Not a new bar, check for trailing stop if enabled
        if(UseTrailing && PositionsTotal() > 0)
            ManageTrailingStop();
        return;
    }

    //--- New bar detected
    lastBarTime = currentBarTime;
    tradedThisBar = false;

    //--- Update dashboard
    UpdateDashboard();

    //--- Check basic filters first
    if(!CheckTradingTime())
        return;

    if(!CheckSpread())
        return;

    //--- Check if we already have an open position
    if(PositionSelect(_Symbol))
    {
        //--- Manage trailing stop if enabled
        if(UseTrailing)
            ManageTrailingStop();
        return; // Don't open new trades if position exists
    }

    //--- Copy indicator values (we need at least 3 bars for crossover detection: 0, 1, 2)
    if(!UpdateIndicators())
        return;

    //--- Check for entry signals on the CLOSED candle (bar index 1)
    CheckForBuySignal();
    CheckForSellSignal();
}

//+------------------------------------------------------------------+
//| Update all indicator buffers                                     |
//+------------------------------------------------------------------+
bool UpdateIndicators()
{
    //--- Copy Fast EMA (current timeframe)
    if(CopyBuffer(handleFastEMA, 0, 0, 3, FastEMA) <= 0)
    {
        Print("Error copying Fast EMA data");
        return false;
    }

    //--- Copy Slow EMA (current timeframe)
    if(CopyBuffer(handleSlowEMA, 0, 0, 3, SlowEMA) <= 0)
    {
        Print("Error copying Slow EMA data");
        return false;
    }

    //--- Copy Fast EMA (higher timeframe)
    if(CopyBuffer(handleFastEMA_HTF, 0, 0, 2, FastEMA_HTF) <= 0)
    {
        Print("Error copying Fast EMA HTF data");
        return false;
    }

    //--- Copy Slow EMA (higher timeframe)
    if(CopyBuffer(handleSlowEMA_HTF, 0, 0, 2, SlowEMA_HTF) <= 0)
    {
        Print("Error copying Slow EMA HTF data");
        return false;
    }

    //--- Copy RSI
    if(CopyBuffer(handleRSI, 0, 0, 2, RSI) <= 0)
    {
        Print("Error copying RSI data");
        return false;
    }

    //--- Copy ADX (main line is buffer 0)
    if(CopyBuffer(handleADX, 0, 0, 3, ADX) <= 0)
    {
        Print("Error copying ADX data");
        return false;
    }

    //--- Copy ATR
    if(CopyBuffer(handleATR, 0, 0, 2, ATR) <= 0)
    {
        Print("Error copying ATR data");
        return false;
    }

    return true;
}

//+------------------------------------------------------------------+
//| Check for BUY signal                                             |
//+------------------------------------------------------------------+
void CheckForBuySignal()
{
    if(tradedThisBar) return;

    //--- BUY Condition 1: Fast EMA crosses above Slow EMA
    // Current bar [1]: FastEMA > SlowEMA
    // Previous bar [2]: FastEMA <= SlowEMA
    bool emaCrossoverBullish = (FastEMA[1] > SlowEMA[1]) && (FastEMA[2] <= SlowEMA[2]);

    if(!emaCrossoverBullish)
        return;

    //--- BUY Condition 2: RSI < Overbought (not overbought)
    bool rsiNotOverbought = RSI[1] < RSI_Overbought;

    if(!rsiNotOverbought)
        return;

    //--- BUY Condition 3: ADX > Threshold AND ADX is rising
    bool adxStrong = (ADX[1] > ADX_Threshold) && (ADX[1] > ADX[2]);

    if(!adxStrong)
        return;

    //--- BUY Condition 4: Higher timeframe bias is bullish
    bool htfBullish = FastEMA_HTF[1] > SlowEMA_HTF[1];

    if(!htfBullish)
        return;

    //--- Optional: Candle confluence filter
    if(UseCandleConfluence)
    {
        if(!IsBullishCandlePattern(1))
            return;
    }

    //--- All conditions met - Execute BUY
    Print("═══ BUY SIGNAL DETECTED ═══");
    Print("FastEMA[1]: ", FastEMA[1], " | SlowEMA[1]: ", SlowEMA[1]);
    Print("RSI[1]: ", RSI[1], " | ADX[1]: ", ADX[1]);
    Print("HTF Bias: BULLISH");

    OpenBuyTrade();
}

//+------------------------------------------------------------------+
//| Check for SELL signal                                            |
//+------------------------------------------------------------------+
void CheckForSellSignal()
{
    if(tradedThisBar) return;

    //--- SELL Condition 1: Fast EMA crosses below Slow EMA
    // Current bar [1]: FastEMA < SlowEMA
    // Previous bar [2]: FastEMA >= SlowEMA
    bool emaCrossoverBearish = (FastEMA[1] < SlowEMA[1]) && (FastEMA[2] >= SlowEMA[2]);

    if(!emaCrossoverBearish)
        return;

    //--- SELL Condition 2: RSI > Oversold (not oversold)
    bool rsiNotOversold = RSI[1] > RSI_Oversold;

    if(!rsiNotOversold)
        return;

    //--- SELL Condition 3: ADX > Threshold AND ADX is rising
    bool adxStrong = (ADX[1] > ADX_Threshold) && (ADX[1] > ADX[2]);

    if(!adxStrong)
        return;

    //--- SELL Condition 4: Higher timeframe bias is bearish
    bool htfBearish = FastEMA_HTF[1] < SlowEMA_HTF[1];

    if(!htfBearish)
        return;

    //--- Optional: Candle confluence filter
    if(UseCandleConfluence)
    {
        if(!IsBearishCandlePattern(1))
            return;
    }

    //--- All conditions met - Execute SELL
    Print("═══ SELL SIGNAL DETECTED ═══");
    Print("FastEMA[1]: ", FastEMA[1], " | SlowEMA[1]: ", SlowEMA[1]);
    Print("RSI[1]: ", RSI[1], " | ADX[1]: ", ADX[1]);
    Print("HTF Bias: BEARISH");

    OpenSellTrade();
}

//+------------------------------------------------------------------+
//| Open BUY trade                                                   |
//+------------------------------------------------------------------+
void OpenBuyTrade()
{
    double entryPrice = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double stopLoss = CalculateStopLoss(ORDER_TYPE_BUY, entryPrice);
    double takeProfit = CalculateTakeProfit(ORDER_TYPE_BUY, entryPrice, stopLoss);
    double lotSize = CalculateLotSize(entryPrice - stopLoss);

    //--- Normalize prices
    stopLoss = NormalizeDouble(stopLoss, _Digits);
    takeProfit = NormalizeDouble(takeProfit, _Digits);
    lotSize = NormalizeLot(lotSize);

    //--- Execute trade
    if(trade.Buy(lotSize, _Symbol, entryPrice, stopLoss, takeProfit, TradeComment))
    {
        Print("✓ BUY Order Opened Successfully");
        Print("Entry: ", entryPrice, " | SL: ", stopLoss, " | TP: ", takeProfit, " | Lot: ", lotSize);
        tradedThisBar = true;
    }
    else
    {
        Print("✗ BUY Order Failed - Error: ", GetLastError(), " | ", trade.ResultRetcodeDescription());
    }
}

//+------------------------------------------------------------------+
//| Open SELL trade                                                  |
//+------------------------------------------------------------------+
void OpenSellTrade()
{
    double entryPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double stopLoss = CalculateStopLoss(ORDER_TYPE_SELL, entryPrice);
    double takeProfit = CalculateTakeProfit(ORDER_TYPE_SELL, entryPrice, stopLoss);
    double lotSize = CalculateLotSize(stopLoss - entryPrice);

    //--- Normalize prices
    stopLoss = NormalizeDouble(stopLoss, _Digits);
    takeProfit = NormalizeDouble(takeProfit, _Digits);
    lotSize = NormalizeLot(lotSize);

    //--- Execute trade
    if(trade.Sell(lotSize, _Symbol, entryPrice, stopLoss, takeProfit, TradeComment))
    {
        Print("✓ SELL Order Opened Successfully");
        Print("Entry: ", entryPrice, " | SL: ", stopLoss, " | TP: ", takeProfit, " | Lot: ", lotSize);
        tradedThisBar = true;
    }
    else
    {
        Print("✗ SELL Order Failed - Error: ", GetLastError(), " | ", trade.ResultRetcodeDescription());
    }
}

//+------------------------------------------------------------------+
//| Calculate Stop Loss                                              |
//+------------------------------------------------------------------+
double CalculateStopLoss(ENUM_ORDER_TYPE orderType, double entryPrice)
{
    double sl = 0.0;

    if(SL_Mode == ATR_BASED)
    {
        //--- ATR-based Stop Loss
        double atrValue = ATR[1] * ATR_Multiplier;

        if(orderType == ORDER_TYPE_BUY)
            sl = entryPrice - atrValue;
        else
            sl = entryPrice + atrValue;
    }
    else // SWING_BASED
    {
        //--- Swing-based Stop Loss (find recent swing low/high)
        if(orderType == ORDER_TYPE_BUY)
        {
            //--- For BUY: place SL below recent swing low
            sl = FindSwingLow(1, SwingLookback);
            double buffer = 5 * _Point; // Small buffer
            sl -= buffer;
        }
        else
        {
            //--- For SELL: place SL above recent swing high
            sl = FindSwingHigh(1, SwingLookback);
            double buffer = 5 * _Point;
            sl += buffer;
        }
    }

    return sl;
}

//+------------------------------------------------------------------+
//| Calculate Take Profit based on Risk-Reward                       |
//+------------------------------------------------------------------+
double CalculateTakeProfit(ENUM_ORDER_TYPE orderType, double entryPrice, double stopLoss)
{
    double slDistance = MathAbs(entryPrice - stopLoss);
    double tpDistance = slDistance * RR_Ratio;
    double tp = 0.0;

    if(orderType == ORDER_TYPE_BUY)
        tp = entryPrice + tpDistance;
    else
        tp = entryPrice - tpDistance;

    return tp;
}

//+------------------------------------------------------------------+
//| Calculate Lot Size                                               |
//+------------------------------------------------------------------+
double CalculateLotSize(double slDistance)
{
    double lotSize = FixedLot;

    if(LotMode == RISK_PERCENT)
    {
        //--- Calculate lot size based on risk percentage
        double accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        double riskAmount = accountBalance * (RiskPercent / 100.0);

        double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
        double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);

        if(tickValue > 0 && tickSize > 0 && slDistance > 0)
        {
            double slInTicks = slDistance / tickSize;
            lotSize = riskAmount / (slInTicks * tickValue);
        }
    }

    return lotSize;
}

//+------------------------------------------------------------------+
//| Normalize lot size according to symbol requirements              |
//+------------------------------------------------------------------+
double NormalizeLot(double lot)
{
    double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

    //--- Round to lot step
    lot = MathFloor(lot / lotStep) * lotStep;

    //--- Ensure within limits
    if(lot < minLot) lot = minLot;
    if(lot > maxLot) lot = maxLot;

    return NormalizeDouble(lot, 2);
}

//+------------------------------------------------------------------+
//| Find swing low in the last N bars                                |
//+------------------------------------------------------------------+
double FindSwingLow(int startBar, int barsCount)
{
    double swingLow = iLow(_Symbol, PERIOD_CURRENT, startBar);

    for(int i = startBar; i < startBar + barsCount; i++)
    {
        double low = iLow(_Symbol, PERIOD_CURRENT, i);
        if(low < swingLow)
            swingLow = low;
    }

    return swingLow;
}

//+------------------------------------------------------------------+
//| Find swing high in the last N bars                               |
//+------------------------------------------------------------------+
double FindSwingHigh(int startBar, int barsCount)
{
    double swingHigh = iHigh(_Symbol, PERIOD_CURRENT, startBar);

    for(int i = startBar; i < startBar + barsCount; i++)
    {
        double high = iHigh(_Symbol, PERIOD_CURRENT, i);
        if(high > swingHigh)
            swingHigh = high;
    }

    return swingHigh;
}

//+------------------------------------------------------------------+
//| Manage trailing stop with Fast EMA                               |
//+------------------------------------------------------------------+
void ManageTrailingStop()
{
    if(!PositionSelect(_Symbol))
        return;

    ulong ticket = PositionGetInteger(POSITION_TICKET);
    double currentSL = PositionGetDouble(POSITION_SL);
    double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
    long posType = PositionGetInteger(POSITION_TYPE);

    double newSL = 0.0;
    bool modifyNeeded = false;

    if(posType == POSITION_TYPE_BUY)
    {
        //--- For BUY: trail SL to Fast EMA if it's above current SL and position is in profit
        double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);

        if(currentPrice > openPrice) // In profit
        {
            double fastEmaValue = FastEMA[1]; // Use closed bar EMA

            if(fastEmaValue > currentSL)
            {
                newSL = NormalizeDouble(fastEmaValue, _Digits);
                modifyNeeded = true;
            }
        }
    }
    else if(posType == POSITION_TYPE_SELL)
    {
        //--- For SELL: trail SL to Fast EMA if it's below current SL and position is in profit
        double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

        if(currentPrice < openPrice) // In profit
        {
            double fastEmaValue = FastEMA[1]; // Use closed bar EMA

            if(fastEmaValue < currentSL || currentSL == 0.0)
            {
                newSL = NormalizeDouble(fastEmaValue, _Digits);
                modifyNeeded = true;
            }
        }
    }

    //--- Modify position if needed
    if(modifyNeeded)
    {
        double currentTP = PositionGetDouble(POSITION_TP);

        if(trade.PositionModify(ticket, newSL, currentTP))
        {
            Print("✓ Trailing Stop Updated - New SL: ", newSL);
        }
        else
        {
            Print("✗ Trailing Stop Modification Failed - Error: ", GetLastError());
        }
    }
}

//+------------------------------------------------------------------+
//| Check if current time is within trading hours                    |
//+------------------------------------------------------------------+
bool CheckTradingTime()
{
    MqlDateTime timeStruct;
    TimeCurrent(timeStruct);
    int currentHour = timeStruct.hour;

    //--- Handle cases where end hour is less than start hour (overnight trading)
    if(EndHour >= StartHour)
    {
        if(currentHour >= StartHour && currentHour <= EndHour)
            return true;
    }
    else
    {
        if(currentHour >= StartHour || currentHour <= EndHour)
            return true;
    }

    return false;
}

//+------------------------------------------------------------------+
//| Check if spread is acceptable                                    |
//+------------------------------------------------------------------+
bool CheckSpread()
{
    long spread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);

    if(spread > MaxSpread)
    {
        Print("Spread too high: ", spread, " (Max: ", MaxSpread, ")");
        return false;
    }

    return true;
}

//+------------------------------------------------------------------+
//| Check for bullish candle patterns (Pinbar or Engulfing)          |
//+------------------------------------------------------------------+
bool IsBullishCandlePattern(int barIndex)
{
    double open = iOpen(_Symbol, PERIOD_CURRENT, barIndex);
    double high = iHigh(_Symbol, PERIOD_CURRENT, barIndex);
    double low = iLow(_Symbol, PERIOD_CURRENT, barIndex);
    double close = iClose(_Symbol, PERIOD_CURRENT, barIndex);

    double bodySize = MathAbs(close - open);
    double totalSize = high - low;
    double upperWick = high - MathMax(open, close);
    double lowerWick = MathMin(open, close) - low;

    //--- Bullish Pinbar: long lower wick, small body, small upper wick
    bool isBullishPinbar = (lowerWick > bodySize * 2.0) &&
                           (upperWick < bodySize * 0.5) &&
                           (close > open);

    //--- Bullish Engulfing: current candle is bullish and engulfs previous bearish candle
    if(barIndex < iBars(_Symbol, PERIOD_CURRENT) - 1)
    {
        double prevOpen = iOpen(_Symbol, PERIOD_CURRENT, barIndex + 1);
        double prevClose = iClose(_Symbol, PERIOD_CURRENT, barIndex + 1);

        bool isBullishEngulfing = (close > open) &&
                                  (prevClose < prevOpen) &&
                                  (open < prevClose) &&
                                  (close > prevOpen);

        return (isBullishPinbar || isBullishEngulfing);
    }

    return isBullishPinbar;
}

//+------------------------------------------------------------------+
//| Check for bearish candle patterns (Pinbar or Engulfing)          |
//+------------------------------------------------------------------+
bool IsBearishCandlePattern(int barIndex)
{
    double open = iOpen(_Symbol, PERIOD_CURRENT, barIndex);
    double high = iHigh(_Symbol, PERIOD_CURRENT, barIndex);
    double low = iLow(_Symbol, PERIOD_CURRENT, barIndex);
    double close = iClose(_Symbol, PERIOD_CURRENT, barIndex);

    double bodySize = MathAbs(close - open);
    double totalSize = high - low;
    double upperWick = high - MathMax(open, close);
    double lowerWick = MathMin(open, close) - low;

    //--- Bearish Pinbar: long upper wick, small body, small lower wick
    bool isBearishPinbar = (upperWick > bodySize * 2.0) &&
                           (lowerWick < bodySize * 0.5) &&
                           (close < open);

    //--- Bearish Engulfing: current candle is bearish and engulfs previous bullish candle
    if(barIndex < iBars(_Symbol, PERIOD_CURRENT) - 1)
    {
        double prevOpen = iOpen(_Symbol, PERIOD_CURRENT, barIndex + 1);
        double prevClose = iClose(_Symbol, PERIOD_CURRENT, barIndex + 1);

        bool isBearishEngulfing = (close < open) &&
                                  (prevClose > prevOpen) &&
                                  (open > prevClose) &&
                                  (close < prevOpen);

        return (isBearishPinbar || isBearishEngulfing);
    }

    return isBearishPinbar;
}

//+------------------------------------------------------------------+
//| Update on-screen dashboard                                       |
//+------------------------------------------------------------------+
void UpdateDashboard()
{
    string status = "WAITING FOR SIGNAL";

    //--- Check current conditions
    bool emaBullish = FastEMA[1] > SlowEMA[1];
    bool emaBearish = FastEMA[1] < SlowEMA[1];
    bool htfBullish = FastEMA_HTF[1] > SlowEMA_HTF[1];
    bool htfBearish = FastEMA_HTF[1] < SlowEMA_HTF[1];

    //--- Determine current bias
    if(emaBullish && htfBullish && RSI[1] < RSI_Overbought && ADX[1] > ADX_Threshold)
        status = "BULLISH BIAS";
    else if(emaBearish && htfBearish && RSI[1] > RSI_Oversold && ADX[1] > ADX_Threshold)
        status = "BEARISH BIAS";

    //--- Build dashboard string
    string dashboard = "\n";
    dashboard += "════════════════════════════════════════════\n";
    dashboard += "   EMA CROSSOVER + RSI/ADX SCALPER\n";
    dashboard += "════════════════════════════════════════════\n";
    dashboard += StringFormat("Status: %s\n", status);
    dashboard += "────────────────────────────────────────────\n";
    dashboard += StringFormat("Fast EMA (%.0f): %.5f\n", (double)FastEMA_Period, FastEMA[1]);
    dashboard += StringFormat("Slow EMA (%.0f): %.5f\n", (double)SlowEMA_Period, SlowEMA[1]);
    dashboard += StringFormat("RSI (%.0f): %.2f\n", (double)RSI_Period, RSI[1]);
    dashboard += StringFormat("ADX (%.0f): %.2f %s\n", (double)ADX_Period, ADX[1],
               ADX[1] > ADX[2] ? "↑" : "↓");
    dashboard += "────────────────────────────────────────────\n";
    dashboard += StringFormat("HTF Bias (%s): %s\n", EnumToString(HigherTimeframe),
               htfBullish ? "BULLISH ↑" : (htfBearish ? "BEARISH ↓" : "NEUTRAL"));
    dashboard += StringFormat("HTF Fast EMA: %.5f\n", FastEMA_HTF[1]);
    dashboard += StringFormat("HTF Slow EMA: %.5f\n", SlowEMA_HTF[1]);
    dashboard += "────────────────────────────────────────────\n";
    dashboard += StringFormat("Spread: %d points (Max: %d)\n",
               (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD), MaxSpread);
    dashboard += StringFormat("Open Positions: %d\n", PositionsTotal());
    dashboard += "════════════════════════════════════════════\n";

    Comment(dashboard);
}
//+------------------------------------------------------------------+
