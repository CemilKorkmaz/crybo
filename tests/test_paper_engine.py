import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from paper_engine import PaperEngine


class TestPaperEngine(unittest.TestCase):
    def test_open_and_close_profit(self):
        e = PaperEngine(starting_balance=10000.0)
        prices = {"BTCUSDT": 100.0}
        pos = e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        self.assertIsNotNone(pos)
        self.assertLess(e.balance, 10000.0)  # maliyet + komisyon düştü
        trade = e.close_position("BTCUSDT", 110.0, "test")
        self.assertIsNotNone(trade)
        self.assertGreater(trade.pnl, 0)  # kârda kapanmalı

    def test_stop_loss_triggers(self):
        e = PaperEngine(starting_balance=10000.0)
        prices = {"BTCUSDT": 100.0}
        e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        trade = e.check_stops("BTCUSDT", high=101.0, low=94.0)
        self.assertIsNotNone(trade)
        self.assertEqual(trade.reason, "stop-loss")
        self.assertLess(trade.pnl, 0)
        self.assertNotIn("BTCUSDT", e.positions)

    def test_take_profit_triggers(self):
        e = PaperEngine(starting_balance=10000.0)
        prices = {"BTCUSDT": 100.0}
        e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        trade = e.check_stops("BTCUSDT", high=111.0, low=99.0)
        self.assertIsNotNone(trade)
        self.assertEqual(trade.reason, "take-profit")
        self.assertGreater(trade.pnl, 0)

    def test_no_double_position(self):
        e = PaperEngine(starting_balance=10000.0)
        prices = {"BTCUSDT": 100.0}
        e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        second = e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        self.assertIsNone(second)

    def test_risk_sizing_caps_position(self):
        e = PaperEngine(starting_balance=10000.0, risk_per_trade=0.01,
                        max_position_pct=0.25)
        prices = {"BTCUSDT": 100.0}
        # Stop çok yakın -> risk hesabı devasa miktar verir ama %25 cap tutmalı
        pos = e.open_position("BTCUSDT", 100.0, 99.99, 110.0, "test", prices)
        self.assertIsNotNone(pos)
        self.assertLessEqual(pos.qty * pos.entry_price, 10000.0 * 0.25 + 1e-6)

    def test_daily_loss_limit_halts(self):
        e = PaperEngine(starting_balance=10000.0, daily_loss_limit=0.03)
        e.balance = 9600.0  # %4 zarar
        self.assertTrue(e.check_daily_limit({"BTCUSDT": 100.0}))
        self.assertTrue(e.trading_halted)
        # Halt varken yeni pozisyon açılmamalı
        pos = e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", {"BTCUSDT": 100.0})
        self.assertIsNone(pos)

    def test_stats_shape(self):
        e = PaperEngine(starting_balance=10000.0)
        prices = {"BTCUSDT": 100.0}
        e.open_position("BTCUSDT", 100.0, 95.0, 110.0, "test", prices)
        e.record_equity(prices)
        e.close_position("BTCUSDT", 110.0, "test")
        e.record_equity(prices)
        stats = e.stats(prices)
        self.assertEqual(stats["num_trades"], 1)
        self.assertEqual(stats["win_rate_pct"], 100.0)
        self.assertIn("max_drawdown_pct", stats)


if __name__ == "__main__":
    unittest.main()
