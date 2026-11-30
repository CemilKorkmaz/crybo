import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from demo_data import generate_candles
from strategy import TrendRiderStrategy


def _candles_from_closes(closes, start=100.0):
    out = []
    for i, c in enumerate(closes):
        out.append({
            "open_time": i * 900000,
            "open": c, "high": c * 1.001, "low": c * 0.999, "close": c,
            "volume": 10.0, "close_time": i * 900000 + 899999,
        })
    return out


class TestStrategy(unittest.TestCase):
    def test_warmup_returns_hold(self):
        s = TrendRiderStrategy()
        sig = s.generate(_candles_from_closes([100.0] * 10), has_position=False)
        self.assertEqual(sig.action, "hold")

    def test_uptrend_produces_buy_at_some_point(self):
        # Önce düşüş, sonra güçlü yükseliş: kesişimde AL üretmeli
        closes = [100.0 - i * 0.5 for i in range(60)] + \
                 [70.0 + i * 1.5 for i in range(60)]
        s = TrendRiderStrategy()
        candles = _candles_from_closes(closes)
        buys = [s.generate(candles[:i + 1], False) for i in range(len(candles))]
        buy_sigs = [b for b in buys if b.action == "buy"]
        self.assertTrue(buy_sigs, "Yükseliş trendinde en az bir AL sinyali beklenir")
        b = buy_sigs[0]
        self.assertLess(b.stop_loss, b.take_profit)

    def test_sell_signal_on_downtrend(self):
        closes = [100.0 + i * 1.0 for i in range(60)] + \
                 [160.0 - i * 2.0 for i in range(60)]
        s = TrendRiderStrategy()
        candles = _candles_from_closes(closes)
        sells = [s.generate(candles[:i + 1], True) for i in range(len(candles))]
        self.assertTrue(any(x.action == "sell" for x in sells),
                        "Düşüş trendinde pozisyon varken SAT sinyali beklenir")

    def test_demo_data_runs(self):
        s = TrendRiderStrategy()
        candles = generate_candles(n=300)
        for i in range(0, len(candles), 10):
            sig = s.generate(candles[:i + 1], has_position=(i % 3 == 0))
            self.assertIn(sig.action, ("buy", "sell", "hold"))


if __name__ == "__main__":
    unittest.main()
