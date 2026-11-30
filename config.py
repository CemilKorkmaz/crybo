"""Yapılandırma: ayarları ortam değişkenlerinden (env / .env dosyası) okur.

Hiçbir API anahtarı koda yazılmaz; hepsi .env dosyasından gelir.
"""
import os


def _load_dotenv(path=".env"):
    """Basit .env okuyucu (python-dotenv bağımlılığı olmadan)."""
    if not os.path.exists(path):
        return
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, _, value = line.partition("=")
            key, value = key.strip(), value.strip().strip('"').strip("'")
            os.environ.setdefault(key, value)


_load_dotenv()


def _get(key, default):
    return os.environ.get(key, default)


class Config:
    def __init__(self):
        # paper  -> canlı veri + sanal para (varsayılan, en güvenlisi)
        # testnet-> Binance Testnet'te gerçek emir, sahte para (anahtar ister)
        # backtest-> geçmiş veriyle test
        # demo   -> sentetik veriyle test (internet gerekmez)
        self.mode = _get("MODE", "paper").lower()
        self.symbols = [
            s.strip().upper()
            for s in _get("SYMBOLS", "BTCUSDT,ETHUSDT,SOLUSDT").split(",")
            if s.strip()
        ]
        self.interval = _get("INTERVAL", "15m")          # mum aralığı
        self.starting_balance = float(_get("STARTING_BALANCE", "10000"))
        self.risk_per_trade = float(_get("RISK_PER_TRADE", "0.01"))      # işlem başına risk %1
        self.max_position_pct = float(_get("MAX_POSITION_PCT", "0.25"))  # pozisyon başına max %25
        self.daily_loss_limit = float(_get("DAILY_LOSS_LIMIT", "0.03"))  # günlük max zarar %3
        self.poll_seconds = int(_get("POLL_SECONDS", "30"))              # canlı döngü aralığı
        self.backtest_days = int(_get("BACKTEST_DAYS", "30"))
        self.api_key = _get("BINANCE_API_KEY", "")
        self.api_secret = _get("BINANCE_API_SECRET", "")
        self.testnet = _get("BINANCE_TESTNET", "true").lower() in ("1", "true", "yes")
