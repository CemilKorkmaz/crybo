"""Al-sat stratejisi: "Trend Rider"

Mantık:
  AL  -> EMA(9) EMA(21)'i yukarı keser + RSI 35-75 aralığında
         + fiyat EMA(21) üstünde + EMA(21) eğimi yukarı (trend filtresi)
  SAT -> fiyat EMA(21) altına düşer VEYA EMA(9) EMA(21)'i aşağı keser
         VEYA RSI >= 78 (aşırı alım)
  Stop-loss  : giriş - 2 x ATR
  Take-profit: giriş + 3 x ATR   (1:1.5 risk/ödül)

Sadece long (spot). Kaldıraç yok — yeni başlayan için en güvenlisi.
"""
from dataclasses import dataclass

from indicators import atr, ema, rsi


@dataclass
class Signal:
    action: str  # "buy" | "sell" | "hold"
    reason: str = ""
    stop_loss: float = None
    take_profit: float = None


class TrendRiderStrategy:
    def __init__(
        self,
        ema_fast=9,
        ema_slow=21,
        rsi_period=14,
        atr_period=14,
        rsi_min=35,
        rsi_max=75,
        rsi_exit=78,
        sl_mult=2.0,
        tp_mult=3.0,
        min_candles=60,
        slope_lookback=5,
    ):
        self.ema_fast = ema_fast
        self.ema_slow = ema_slow
        self.rsi_period = rsi_period
        self.atr_period = atr_period
        self.rsi_min = rsi_min
        self.rsi_max = rsi_max
        self.rsi_exit = rsi_exit
        self.sl_mult = sl_mult
        self.tp_mult = tp_mult
        self.min_candles = min_candles
        self.slope_lookback = slope_lookback

    def analyze(self, candles):
        """Mum listesinden indikatörleri hesaplar, son değerleri döndürür."""
        closes = [c["close"] for c in candles]
        highs = [c["high"] for c in candles]
        lows = [c["low"] for c in candles]
        return {
            "ema_fast": ema(closes, self.ema_fast),
            "ema_slow": ema(closes, self.ema_slow),
            "rsi": rsi(closes, self.rsi_period),
            "atr": atr(highs, lows, closes, self.atr_period),
            "close": closes[-1],
        }

    def generate(self, candles, has_position):
        """Son mumdaki sinyali üretir. `candles` kapanmış mumları içermelidir."""
        if len(candles) < self.min_candles:
            return Signal("hold", "ısınma aşaması (yetersiz veri)")

        ind = self.analyze(candles)
        ef, es, r, a = ind["ema_fast"], ind["ema_slow"], ind["rsi"], ind["atr"]
        price = ind["close"]

        if any(v is None for v in (ef[-1], es[-1], r[-1], a[-1], ef[-2], es[-2])):
            return Signal("hold", "indikatörler henüz hazır değil")

        if not has_position:
            crossed_up = ef[-2] <= es[-2] and ef[-1] > es[-1]
            # Trend filtresi: EMA(21) son N mumda yükseliyor olmalı
            lb = self.slope_lookback
            trend_up = (
                es[-1 - lb] is not None and es[-1] > es[-1 - lb]
            )
            if (crossed_up and trend_up and self.rsi_min <= r[-1] <= self.rsi_max
                    and price > es[-1]):
                sl = price - self.sl_mult * a[-1]
                tp = price + self.tp_mult * a[-1]
                return Signal(
                    "buy",
                    f"EMA kesişimi + RSI {r[-1]:.0f} + yükselen trend",
                    stop_loss=sl,
                    take_profit=tp,
                )
            return Signal("hold", "al sinyali yok")

        # Pozisyon açıkken çıkış sinyalleri
        crossed_down = ef[-2] >= es[-2] and ef[-1] < es[-1]
        if crossed_down:
            return Signal("sell", "EMA aşağı kesti")
        if price < es[-1]:
            return Signal("sell", "fiyat EMA21 altına düştü")
        if r[-1] >= self.rsi_exit:
            return Signal("sell", f"RSI aşırı alım ({r[-1]:.0f})")
        return Signal("hold", "pozisyon taşınıyor")
