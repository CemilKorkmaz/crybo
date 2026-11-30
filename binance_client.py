"""Binance REST API istemcisi.

- Piyasa verileri (klines, fiyat) HERKESE AÇIKTIR — API anahtarı gerekmez.
- Emir göndermek için API anahtarı gerekir ve sadece TESTNET'te kullanılmalıdır.
"""
import hashlib
import hmac
import time

import requests


class BinanceError(Exception):
    pass


class BinanceClient:
    def __init__(self, api_key="", api_secret="", testnet=True, timeout=10):
        self.api_key = api_key
        self.api_secret = api_secret
        self.base = "https://testnet.binance.vision" if testnet else "https://api.binance.com"
        self.timeout = timeout
        self.session = requests.Session()

    # ---------- herkese açık veri ----------
    def _get(self, path, params=None):
        try:
            r = self.session.get(self.base + path, params=params, timeout=self.timeout)
            r.raise_for_status()
            return r.json()
        except requests.RequestException as e:
            raise BinanceError(f"Binance isteği başarısız ({path}): {e}") from e

    @staticmethod
    def _parse_kline(k):
        return {
            "open_time": int(k[0]),
            "open": float(k[1]),
            "high": float(k[2]),
            "low": float(k[3]),
            "close": float(k[4]),
            "volume": float(k[5]),
            "close_time": int(k[6]),
        }

    def get_klines(self, symbol, interval="15m", limit=500, start_time=None, end_time=None):
        params = {"symbol": symbol, "interval": interval, "limit": limit}
        if start_time is not None:
            params["startTime"] = start_time
        if end_time is not None:
            params["endTime"] = end_time
        raw = self._get("/api/v3/klines", params)
        return [self._parse_kline(k) for k in raw]

    def get_klines_range(self, symbol, interval, start_ms, end_ms, page_limit=1000):
        """Tarih aralığındaki TÜM mumları çeker (backtest için, sayfalı)."""
        out = []
        cursor = start_ms
        while cursor < end_ms:
            batch = self.get_klines(symbol, interval, limit=page_limit,
                                    start_time=cursor, end_time=end_ms)
            if not batch:
                break
            out.extend(batch)
            cursor = batch[-1]["open_time"] + 1
            if len(batch) < page_limit:
                break
        return out

    def get_price(self, symbol):
        data = self._get("/api/v3/ticker/price", {"symbol": symbol})
        return float(data["price"])

    # ---------- testnet emirleri (anahtar ister) ----------
    def _signed_post(self, path, params):
        if not self.api_key or not self.api_secret:
            raise BinanceError(
                "API anahtarı tanımlı değil. .env dosyasına BINANCE_API_KEY ve "
                "BINANCE_API_SECRET ekle (Binance Testnet'ten al)."
            )
        params = dict(params)
        params["timestamp"] = int(time.time() * 1000)
        query = "&".join(f"{k}={v}" for k, v in params.items())
        params["signature"] = hmac.new(
            self.api_secret.encode(), query.encode(), hashlib.sha256
        ).hexdigest()
        try:
            r = self.session.post(
                self.base + path,
                params=params,
                headers={"X-MBX-APIKEY": self.api_key},
                timeout=self.timeout,
            )
            r.raise_for_status()
            return r.json()
        except requests.RequestException as e:
            raise BinanceError(f"Emir gönderilemedi: {e}") from e

    def place_market_order(self, symbol, side, quantity):
        """Piyasa emri gönderir (sadece testnet'te kullan)."""
        return self._signed_post("/api/v3/order", {
            "symbol": symbol,
            "side": side,  # "BUY" | "SELL"
            "type": "MARKET",
            "quantity": quantity,
        })
