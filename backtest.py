"""Geçmiş veriyle strateji testi (backtest).

Aynı strateji + aynı paper motoru kullanılır; tek fark fiyatların
geçmiş mumlardan gelmesidir. Böylece canlıda ne olacağını önceden görürsün.
"""
from paper_engine import PaperEngine
from strategy import TrendRiderStrategy


def run_backtest(candles_by_symbol, strategy=None, engine=None):
    """candles_by_symbol: {symbol: [mum, mum, ...]} — hepsi aynı zaman aralığında olmalı."""
    strategy = strategy or TrendRiderStrategy()
    engine = engine or PaperEngine()
    symbols = list(candles_by_symbol.keys())
    n = max(len(c) for c in candles_by_symbol.values())

    for i in range(n):
        prices = {}
        for sym in symbols:
            candles = candles_by_symbol[sym]
            if i >= len(candles):
                continue
            candle = candles[i]
            prices[sym] = candle["close"]
            # 1) önce stop/TP kontrolü (bu mumun high/low aralığıyla)
            engine.check_stops(sym, candle["high"], candle["low"])
            # 2) sinyal üret (kapanmış mumlarla)
            window = candles[: i + 1]
            signal = strategy.generate(window, sym in engine.positions)
            if signal.action == "buy":
                engine.open_position(sym, candle["close"], signal.stop_loss,
                                     signal.take_profit, signal.reason, prices)
            elif signal.action == "sell":
                engine.close_position(sym, candle["close"], signal.reason)
        if prices:
            engine.record_equity(prices)

    # Açık pozisyonları son fiyattan kapat (rapor temiz olsun)
    final_prices = {s: c[-1]["close"] for s, c in candles_by_symbol.items() if c}
    for sym in list(engine.positions.keys()):
        engine.close_position(sym, final_prices[sym], "backtest sonu")
    engine.record_equity(final_prices)
    return engine, engine.stats(final_prices)
