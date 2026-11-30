import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backtest import run_backtest
from demo_data import generate_multi
from paper_engine import PaperEngine


class TestBacktest(unittest.TestCase):
    def test_backtest_on_demo_data(self):
        candles = generate_multi(["BTCUSDT", "ETHUSDT"], n=800)
        engine, stats = run_backtest(candles, engine=PaperEngine(10000.0))
        self.assertGreater(stats["num_trades"], 0, "Demo veride işlem yapılmalı")
        self.assertGreater(len(engine.equity_history), 0)
        self.assertGreater(stats["final_equity"], 0)
        # Tüm pozisyonlar kapanmış olmalı
        self.assertEqual(len(engine.positions), 0)

    def test_backtest_single_symbol(self):
        candles = {"BTCUSDT": generate_multi(["BTCUSDT"], n=500)["BTCUSDT"]}
        engine, stats = run_backtest(candles, engine=PaperEngine(5000.0))
        self.assertEqual(stats["starting_equity"], 5000.0)


if __name__ == "__main__":
    unittest.main()
