# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MQL5 Expert Advisor implementing momentum scalping via EMA crossovers with RSI/ADX filters. See README.md for full strategy details and user documentation.

## MQL5 Development Context

**No unit testing framework exists for MQL5**. All testing is done through MT5 Strategy Tester (backtesting with historical data) or forward testing on demo accounts. The EA must be compiled in MetaEditor (F7) and produces a .ex5 executable that runs inside MetaTrader 5.

## Code Architecture

### Indicator Management
All indicators are initialized as handles in `OnInit()` and released in `OnDeinit()`. The EA uses:
- Current timeframe indicators: Fast/Slow EMA, RSI, ADX, ATR
- Higher timeframe indicators: Fast/Slow EMA (for trend bias filter)

Indicator buffers are copied on each new bar in `UpdateIndicators()`. Arrays are set as series (reverse indexing: 0=current, 1=last closed).

### Signal Detection Flow
1. **OnTick()** checks for new bar (comparing `lastBarTime`)
2. On new bar: Update all indicators via `UpdateIndicators()`
3. Check filters: trading time, spread, existing position
4. **CheckForBuySignal()** / **CheckForSellSignal()** evaluate all entry conditions on bar [1]
5. If signal valid → calculate SL/TP → execute trade via CTrade

### Position Management
- **One position at a time**: EA exits immediately if position exists (prevents pyramiding)
- **Trailing stop**: If `UseTrailing=true`, `ManageTrailingStop()` runs every tick, moving SL to Fast EMA when in profit
- All trades use CTrade class (`#include <Trade\Trade.mqh>`) with proper error handling

### Critical MQL5 Patterns
- **Never use bar [0] for entry signals** (current forming candle) - always use bar [1] (last closed candle)
- **Array indexing**: Arrays must be set as series with `ArraySetAsSeries(array, true)` for proper reverse indexing
- **Indicator handles**: Must be valid (check `!= INVALID_HANDLE`) and released in OnDeinit to prevent memory leaks
- **Price normalization**: All SL/TP prices must be normalized to `_Digits`, lots normalized to symbol's lot step
- **CTrade error handling**: Always check trade.ResultRetcode() and log errors

## Input Parameter Structure

Parameters use `input group` directives organized as: EMA Settings, RSI Settings, ADX Settings, Higher Timeframe Filter, Candle Confluence, Stop Loss, Take Profit, Trailing Stop, Money Management, Trade Filters, EA Settings. Maintain this grouping when adding new parameters.

## File Structure

This EA is intentionally monolithic (single .mq5 file) for easy deployment. Complex EAs can use `.mqh` include files in an `/Include/` directory, and optimized parameter sets can be saved as `.set` files in `/Presets/`.

## Modification Guidelines

**When adding new indicators**:
1. Add input parameters in appropriate group
2. Declare handle and buffer array globally
3. Initialize handle in `OnInit()` with validation
4. Set buffer as series: `ArraySetAsSeries(buffer, true)`
5. Copy buffer data in `UpdateIndicators()`
6. Release handle in `OnDeinit()`

**When modifying entry logic**:
- Always evaluate on bar [1], never bar [0]
- Preserve the crossover detection pattern (current vs previous bar comparison)
- Log all conditions in Print() statements for debugging in MT5 journal
- Update dashboard display in `UpdateDashboard()` to reflect new conditions

**Performance considerations**:
- Indicator calculations are done by MT5, not manually in code
- Avoid unnecessary array copies or loops
- Check for new bar before recalculating (don't recalculate every tick)
- Use `PositionSelect()` check early to skip logic when position exists

## MQL5-Specific Development Notes

- **Debugging**: Use `Print()` for logging - output appears in MT5 Terminal → Experts tab
- **Dashboard**: `UpdateDashboard()` uses `Comment()` to display chart info
- **Symbol compatibility**: EA uses `_Symbol`, `_Digits`, `_Point` built-ins - works on any symbol
