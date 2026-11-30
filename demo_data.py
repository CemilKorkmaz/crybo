"""Sentetik (sahte) mum verisi üretici.

İnternet olmadan botu test etmek için kullanılır. Fiyat; yükseliş /
düşüş / yatay rejimlerin rastgele değiştiği bir random-walk ile üretilir,
böylece strateji gerçekçi koşullarda test edilir.
"""
import random


def generate_candles(symbol="BTCUSDT", n=1500, start_price=60000.0,
                     interval_ms=900000, seed=42):
    rng = random.Random(seed)
    candles = []
    price = start_price
    t = 1700000000000
    regime = 0
    regime_left = 0
    for _ in range(n):
        if regime_left <= 0:
            regime = rng.choice([-1, 0, 1, 1])
            regime_left = rng.randint(100, 300)
        regime_left -= 1
        drift = regime * 0.0025
        vol = 0.004
        o = price
        c = o * (1 + drift + rng.gauss(0, vol))
        h = max(o, c) * (1 + abs(rng.gauss(0, vol * 0.4)))
        l = min(o, c) * (1 - abs(rng.gauss(0, vol * 0.4)))
        candles.append({
            "open_time": t,
            "open": o, "high": h, "low": l, "close": c,
            "volume": rng.uniform(10, 100),
            "close_time": t + interval_ms - 1,
        })
        price = c
        t += interval_ms
    return candles


def generate_multi(symbols, n=1500, interval_ms=900000, seed=42):
    """Birden fazla sembol için aynı zaman damgalı sentetik veri."""
    base = {"BTCUSDT": 60000.0, "ETHUSDT": 3000.0, "SOLUSDT": 150.0,
            "BNBUSDT": 500.0, "XRPUSDT": 0.6, "DOGEUSDT": 0.15}
    return {
        sym: generate_candles(sym, n=n, start_price=base.get(sym, 100.0),
                              interval_ms=interval_ms, seed=seed + i)
        for i, sym in enumerate(symbols)
    }
