import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from indicators import atr, ema, rsi, sma


class TestIndicators(unittest.TestCase):
    def test_sma(self):
        out = sma([1, 2, 3, 4, 5], 3)
        self.assertIsNone(out[0])
        self.assertIsNone(out[1])
        self.assertAlmostEqual(out[2], 2.0)
        self.assertAlmostEqual(out[4], 4.0)

    def test_sma_too_short(self):
        self.assertEqual(sma([1, 2], 5), [None, None])

    def test_ema_monotonic_up(self):
        vals = list(range(1, 101))
        out = ema(vals, 10)
        self.assertIsNone(out[8])
        self.assertIsNotNone(out[9])
        # Yükselen seride EMA her adımda artmalı
        for i in range(10, len(out)):
            self.assertGreater(out[i], out[i - 1])

    def test_rsi_all_gains_is_100(self):
        out = rsi(list(range(1, 60)), 14)
        self.assertAlmostEqual(out[-1], 100.0)

    def test_rsi_all_losses_is_0(self):
        out = rsi(list(range(60, 0, -1)), 14)
        self.assertAlmostEqual(out[-1], 0.0)

    def test_rsi_range(self):
        closes = [100 + (i % 7) * 2 - (i % 3) for i in range(100)]
        out = rsi(closes, 14)
        for v in out:
            if v is not None:
                self.assertGreaterEqual(v, 0.0)
                self.assertLessEqual(v, 100.0)

    def test_atr_positive(self):
        closes = [100.0] * 30
        highs = [101.0] * 30
        lows = [99.0] * 30
        out = atr(highs, lows, closes, 14)
        self.assertAlmostEqual(out[-1], 2.0)


if __name__ == "__main__":
    unittest.main()
