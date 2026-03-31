# EMA Crossover + RSI/ADX Scalper

A professional MQL5 Expert Advisor for MetaTrader 5 implementing a momentum scalping strategy based on EMA crossovers with RSI and ADX filters.

## Strategy Overview

**Type**: Momentum Scalping  
**Best Markets**: Trending markets with clear directional movement  
**Timeframes**: M1, M5 (scalping)  
**Instruments**: XAUUSD, BTCUSD, US30, major forex pairs during trending sessions

### Core Logic

The EA trades EMA crossovers (Fast EMA 9 / Slow EMA 21) confirmed by multiple filters:
- **RSI Filter**: Avoids overbought/oversold extremes
- **ADX Strength**: Confirms trend strength (ADX > 25) and rising momentum
- **Higher Timeframe Bias**: Aligns with larger timeframe trend direction
- **Optional Candle Patterns**: Pinbar or Engulfing confluence

### Entry Conditions

**Long Entry** (all must be true):
1. Fast EMA crosses above Slow EMA
2. RSI < 80 (not overbought)
3. ADX > 25 AND ADX rising
4. Higher timeframe: Fast EMA > Slow EMA (bullish bias)
5. Optional: Bullish pinbar or engulfing pattern

**Short Entry** (all must be true):
1. Fast EMA crosses below Slow EMA
2. RSI > 20 (not oversold)
3. ADX > 25 AND ADX rising
4. Higher timeframe: Fast EMA < Slow EMA (bearish bias)
5. Optional: Bearish pinbar or engulfing pattern

**Important**: All signals are evaluated on closed candles only (no repainting).

### Risk Management

**Stop Loss Options**:
- **ATR Mode** (default): 0.8 × ATR(14) from entry
- **Swing Mode**: Below/above recent swing low/high (last 5 candles)

**Take Profit**: Calculated using risk-reward ratio (default 1.8:1)

**Trailing Stop**: Optional Fast EMA trailing (moves SL to Fast EMA when in profit)

**Position Sizing**:
- Fixed lot size
- Risk-based (% of account balance)

## Installation & Setup

### 1. Copy to MetaTrader 5

```bash
# Copy the EA to your MT5 Experts folder
cp EMA_Crossover_RSI_ADX_Scalper.mq5 ~/MetaTrader5/MQL5/Experts/

# Or on Windows
copy EMA_Crossover_RSI_ADX_Scalper.mq5 "C:\Users\YourName\AppData\Roaming\MetaQuotes\Terminal\<instance>\MQL5\Experts\"
```

Required directory structure:
```
MetaTrader5/
└── MQL5/
    └── Experts/
        └── EMA_Crossover_RSI_ADX_Scalper.mq5
```

### 2. Compile the EA

1. Open MetaEditor (press F4 from MT5 or launch standalone)
2. Navigate to: File → Open Data Folder → MQL5 → Experts
3. Open `EMA_Crossover_RSI_ADX_Scalper.mq5`
4. Click **Compile** button or press **F7**
5. Verify: **0 errors, 0 warnings** in the Errors tab

### 3. Attach to Chart

1. In MT5, open a chart (recommended: XAUUSD M5 or BTCUSD M1)
2. Navigator → Expert Advisors → EMA_Crossover_RSI_ADX_Scalper
3. Drag and drop onto the chart
4. Configure parameters (see below)
5. Enable AutoTrading (button in toolbar)

## Configuration Parameters

### EMA Settings
- **FastEMA_Period** (default: 9) - Fast moving average period
- **SlowEMA_Period** (default: 21) - Slow moving average period

### RSI Settings
- **RSI_Period** (default: 14) - RSI calculation period
- **RSI_Overbought** (default: 80) - Upper threshold (70-80 range)
- **RSI_Oversold** (default: 20) - Lower threshold (20-30 range)

### ADX Settings
- **ADX_Period** (default: 14) - ADX calculation period
- **ADX_Threshold** (default: 25) - Minimum ADX value for trend confirmation

### Higher Timeframe Filter
- **HigherTimeframe** (default: H1) - Timeframe for trend bias confirmation

### Candle Confluence Filter
- **UseCandleConfluence** (default: false) - Enable pinbar/engulfing pattern filter

### Stop Loss Settings
- **SL_Mode** (default: ATR_BASED) - Stop loss calculation method
  - ATR_BASED: Uses ATR indicator
  - SWING_BASED: Uses recent swing high/low
- **ATR_Period** (default: 14) - ATR calculation period
- **ATR_Multiplier** (default: 0.8) - ATR multiplier for SL distance
- **SwingLookback** (default: 5) - Bars to look back for swing points

### Take Profit Settings
- **RR_Ratio** (default: 1.8) - Risk-reward ratio

### Trailing Stop
- **UseTrailing** (default: false) - Enable Fast EMA trailing stop

### Money Management
- **LotMode** (default: FIXED_LOT) - Position sizing method
  - FIXED_LOT: Use fixed lot size
  - RISK_PERCENT: Calculate lot based on risk %
- **FixedLot** (default: 0.01) - Fixed lot size
- **RiskPercent** (default: 1.0) - Risk percentage per trade

### Trade Filters
- **MaxSpread** (default: 30) - Maximum allowed spread in points
- **StartHour** (default: 0) - Trading start hour (0-23)
- **EndHour** (default: 23) - Trading end hour (0-23)

### EA Settings
- **MagicNumber** (default: 234567) - Unique identifier for this EA's trades
- **TradeComment** (default: "EMA_RSI_ADX") - Comment on trades
- **Slippage** (default: 10) - Maximum slippage in points

## Backtesting & Optimization

### Running Backtest

1. Open Strategy Tester: **View → Strategy Tester** (Ctrl+R)
2. Select:
   - Expert Advisor: EMA_Crossover_RSI_ADX_Scalper
   - Symbol: XAUUSD (or BTCUSD, US30)
   - Timeframe: M5
   - Date Range: Last 6-12 months
   - Mode: Every tick (most accurate)
3. Click **Start**

### Optimization

1. In Strategy Tester, click **Optimization** tab
2. Select parameters to optimize (recommended):
   - FastEMA_Period (range: 5-15)
   - SlowEMA_Period (range: 15-30)
   - RSI_Overbought (range: 70-85)
   - RSI_Oversold (range: 15-30)
   - ADX_Threshold (range: 20-35)
   - RR_Ratio (range: 1.5-3.0)
   - ATR_Multiplier (range: 0.5-1.5)
3. Select **Genetic Algorithm**
4. Click **Start**

### Key Metrics to Analyze
- **Profit Factor**: Should be > 1.5
- **Drawdown**: Keep under 20%
- **Win Rate**: Target 40-60%
- **Recovery Factor**: > 3.0
- **Sharpe Ratio**: Higher is better

### Forward Testing
Always forward test on a demo account for at least 1-2 weeks before going live.

## On-Screen Dashboard

The EA displays real-time information on the chart:
- Current status (Waiting, Bullish Bias, Bearish Bias)
- Fast/Slow EMA values
- RSI value
- ADX value and direction (↑/↓)
- Higher timeframe bias
- Current spread
- Open positions count

## Trading Rules & Tips

### Best Practice
1. **Demo First**: Always test on demo before live trading
2. **Trending Markets**: This strategy works best in trending conditions
3. **Avoid Ranging Markets**: Consider disabling during consolidation/sideways markets
4. **News Events**: Disable during high-impact news (NFP, FOMC, etc.)
5. **Spread Management**: Keep MaxSpread tight during volatile sessions
6. **Time Filters**: Use StartHour/EndHour to trade only during optimal sessions

### Symbol-Specific Settings

**XAUUSD (Gold)**:
- Timeframe: M5
- MaxSpread: 30
- ATR_Multiplier: 0.8
- RR_Ratio: 1.8-2.0

**BTCUSD (Bitcoin)**:
- Timeframe: M5 or M15
- MaxSpread: 50
- ATR_Multiplier: 1.0
- RR_Ratio: 1.5-2.0

**US30 (Dow Jones)**:
- Timeframe: M1 or M5
- MaxSpread: 20
- ATR_Multiplier: 0.7
- RR_Ratio: 1.8-2.5

### Risk Warning
Trading involves significant risk. Never trade with money you cannot afford to lose. Past performance does not guarantee future results. Always use proper risk management.

## Debugging & Logs

- **MT5 Journal**: View → Toolbox → Experts tab shows all EA log messages
- **Entry Signals**: EA logs detailed entry conditions when signals are detected
- **Trade Execution**: Success/failure messages logged with error codes
- **Dashboard**: Real-time status displayed on chart

## Support

For issues or questions:
- Check MT5 Experts log for error messages
- Verify all input parameters are within recommended ranges
- Ensure sufficient margin and proper broker settings
- Test on demo account first

## License

This EA is provided as-is for educational and trading purposes.

---

**Version**: 1.00  
**Build**: Production Ready  
**Last Updated**: 2026-03-31
