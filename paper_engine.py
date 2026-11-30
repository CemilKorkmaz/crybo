"""Sanal (paper) işlem motoru.

Gerçek para yok — ama gerçekçi: Binance spot komisyonu (%0.1) ve
slippage (kayma) hesaba katılır, böylece sonuçlar iyimser değil
gerçeğe yakın olur.
"""
from dataclasses import dataclass
from datetime import datetime, timezone


def _now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


@dataclass
class Position:
    symbol: str
    qty: float
    entry_price: float
    stop_loss: float
    take_profit: float
    entry_time: str
    entry_reason: str = ""
    entry_fee: float = 0.0


@dataclass
class Trade:
    symbol: str
    side: str  # "BUY" | "SELL"
    qty: float
    price: float
    fee: float
    time: str
    reason: str
    pnl: float = 0.0  # sadece SELL'de dolar bazında gerçekleşen kâr/zarar


class PaperEngine:
    def __init__(
        self,
        starting_balance=10000.0,
        fee_rate=0.001,        # Binance spot taker komisyonu
        slippage=0.0005,       # %0.05 kayma
        risk_per_trade=0.01,   # işlem başına risk: bakiyenin %1'i
        max_position_pct=0.25, # tek pozisyona bakiyenin max %25'i
        daily_loss_limit=0.03, # günlük max zarar %3 -> gün içi dur
    ):
        self.starting_balance = starting_balance
        self.balance = starting_balance
        self.fee_rate = fee_rate
        self.slippage = slippage
        self.risk_per_trade = risk_per_trade
        self.max_position_pct = max_position_pct
        self.daily_loss_limit = daily_loss_limit
        self.positions = {}          # symbol -> Position
        self.trades = []             # tüm işlemler (BUY+SELL)
        self.equity_history = []     # bakiye+pozisyon değeri geçmişi
        self.day_start_equity = starting_balance
        self.trading_halted = False
        self.halt_reason = ""

    # ---------- bakiye ----------
    def equity(self, prices):
        """Toplam öz kaynak: nakit + açık pozisyonların güncel değeri."""
        total = self.balance
        for sym, pos in self.positions.items():
            total += pos.qty * prices.get(sym, pos.entry_price)
        return total

    def record_equity(self, prices):
        eq = self.equity(prices)
        self.equity_history.append(eq)
        return eq

    def new_day(self, prices):
        """Yeni güne geçince günlük limiti sıfırla."""
        self.day_start_equity = self.equity(prices)
        self.trading_halted = False
        self.halt_reason = ""

    def check_daily_limit(self, prices):
        eq = self.equity(prices)
        if self.day_start_equity > 0 and eq <= self.day_start_equity * (1 - self.daily_loss_limit):
            self.trading_halted = True
            self.halt_reason = f"günlük zarar limiti doldu (öz kaynak {eq:.2f} USDT)"
        return self.trading_halted

    # ---------- pozisyon büyüklüğü ----------
    def position_size(self, symbol, price, stop_loss, prices):
        """Riske göre pozisyon büyüklüğü: risk tutarı / (giriş - stop)."""
        eq = self.equity(prices)
        risk_amount = eq * self.risk_per_trade
        per_unit_risk = price - stop_loss
        if per_unit_risk <= 0:
            return 0.0
        qty = risk_amount / per_unit_risk
        max_notional = eq * self.max_position_pct
        if qty * price > max_notional:
            qty = max_notional / price
        if qty * price > self.balance:
            qty = self.balance / price
        return qty

    # ---------- işlemler ----------
    def open_position(self, symbol, price, stop_loss, take_profit, reason, prices):
        if symbol in self.positions or self.trading_halted:
            return None
        fill = price * (1 + self.slippage)  # alışta biraz pahalıya al
        qty = self.position_size(symbol, fill, stop_loss, prices)
        if qty <= 0:
            return None
        cost = qty * fill
        fee = cost * self.fee_rate
        if cost + fee > self.balance:
            return None
        self.balance -= cost + fee
        pos = Position(symbol, qty, fill, stop_loss, take_profit, _now(), reason, entry_fee=fee)
        self.positions[symbol] = pos
        self.trades.append(Trade(symbol, "BUY", qty, fill, fee, pos.entry_time, reason))
        return pos

    def close_position(self, symbol, price, reason):
        pos = self.positions.pop(symbol, None)
        if not pos:
            return None
        fill = price * (1 - self.slippage)  # satışta biraz ucuza sat
        proceeds = pos.qty * fill
        fee = proceeds * self.fee_rate
        self.balance += proceeds - fee
        pnl = proceeds - fee - (pos.qty * pos.entry_price + pos.entry_fee)
        trade = Trade(symbol, "SELL", pos.qty, fill, fee, _now(), reason, pnl=pnl)
        self.trades.append(trade)
        return trade

    def check_stops(self, symbol, high, low):
        """Stop-loss / take-profit tetiklendiyse pozisyonu kapatır."""
        pos = self.positions.get(symbol)
        if not pos:
            return None
        if low <= pos.stop_loss:
            return self.close_position(symbol, pos.stop_loss, "stop-loss")
        if high >= pos.take_profit:
            return self.close_position(symbol, pos.take_profit, "take-profit")
        return None

    # ---------- istatistik ----------
    def stats(self, final_prices):
        eq = self.equity(final_prices)
        sells = [t for t in self.trades if t.side == "SELL"]
        wins = [t for t in sells if t.pnl > 0]
        losses = [t for t in sells if t.pnl <= 0]
        gross_profit = sum(t.pnl for t in wins)
        gross_loss = abs(sum(t.pnl for t in losses))
        max_dd = 0.0
        peak = self.starting_balance
        for e in self.equity_history:
            peak = max(peak, e)
            dd = (peak - e) / peak if peak else 0.0
            max_dd = max(max_dd, dd)
        return {
            "starting_equity": self.starting_balance,
            "final_equity": eq,
            "total_return_pct": (eq / self.starting_balance - 1) * 100 if self.starting_balance else 0.0,
            "num_trades": len(sells),
            "win_rate_pct": (len(wins) / len(sells) * 100) if sells else 0.0,
            "profit_factor": (gross_profit / gross_loss) if gross_loss > 0 else float("inf"),
            "max_drawdown_pct": max_dd * 100,
            "best_trade": max((t.pnl for t in sells), default=0.0),
            "worst_trade": min((t.pnl for t in sells), default=0.0),
        }
