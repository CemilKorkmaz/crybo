"""Crybo — Binance üzerinde çalışan kripto işlem botu.

Modlar:
  demo     : sentetik veriyle test (internet gerekmez, hemen dene)
  backtest : Binance geçmiş verisiyle strateji testi
  paper    : CANLI veri + sanal para (API anahtarı gerekmez) <- varsayılan
  testnet  : Binance Testnet'te gerçek emir, sahte para (API anahtarı ister)

Kullanım:
  python bot.py --mode demo
  python bot.py --mode backtest --days 30
  python bot.py --mode paper --duration 60        # 60 dk çalış, raporla
  python bot.py --mode testnet                    # .env'de anahtar gerekli
"""
import argparse
import csv
import os
import sys
import time
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from backtest import run_backtest
from binance_client import BinanceClient, BinanceError
from config import Config
from demo_data import generate_multi
from paper_engine import PaperEngine
from report import print_summary, write_html_report
from strategy import TrendRiderStrategy

DATA_DIR = "data"
TRADES_CSV = os.path.join(DATA_DIR, "trades.csv")


def _append_trades_csv(engine, logged_count):
    """Yeni işlemleri CSV'ye ekler, yeni sayıyı döndürür."""
    os.makedirs(DATA_DIR, exist_ok=True)
    new = engine.trades[logged_count:]
    if not new:
        return logged_count
    write_header = not os.path.exists(TRADES_CSV)
    with open(TRADES_CSV, "a", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        if write_header:
            w.writerow(["time", "symbol", "side", "qty", "price", "fee", "pnl", "reason"])
        for t in new:
            w.writerow([t.time, t.symbol, t.side, f"{t.qty:.8f}", f"{t.price:.6f}",
                        f"{t.fee:.4f}", f"{t.pnl:.4f}" if t.side == "SELL" else "", t.reason])
    return len(engine.trades)


def _make_engine(cfg):
    return PaperEngine(
        starting_balance=cfg.starting_balance,
        risk_per_trade=cfg.risk_per_trade,
        max_position_pct=cfg.max_position_pct,
        daily_loss_limit=cfg.daily_loss_limit,
    )


# ---------------- MOD: demo ----------------
def run_demo(cfg):
    print("DEMO modu: sentetik veriyle backtest çalıştırılıyor (internet yok)...\n")
    candles = generate_multi(cfg.symbols, n=1500)
    engine, stats = run_backtest(candles, engine=_make_engine(cfg))
    print_summary(stats, "DEMO SONUCU (sentetik veri)")
    path = write_html_report(engine, stats, os.path.join(DATA_DIR, "demo_report.html"),
                             "Crybo Demo Raporu")
    print(f"HTML rapor: {path}")
    _append_trades_csv(engine, 0)
    print(f"İşlem logu: {TRADES_CSV}")


# ---------------- MOD: backtest ----------------
def run_backtest_mode(cfg):
    client = BinanceClient(testnet=cfg.testnet)
    end_ms = int(time.time() * 1000)
    start_ms = end_ms - cfg.backtest_days * 24 * 60 * 60 * 1000
    candles = {}
    for sym in cfg.symbols:
        print(f"{sym} verisi çekiliyor ({cfg.backtest_days} gün, {cfg.interval})...")
        candles[sym] = client.get_klines_range(sym, cfg.interval, start_ms, end_ms)
        print(f"  -> {len(candles[sym])} mum alındı")
    engine, stats = run_backtest(candles, engine=_make_engine(cfg))
    print_summary(stats, f"BACKTEST SONUCU ({cfg.backtest_days} gün, {cfg.interval})")
    path = write_html_report(engine, stats, os.path.join(DATA_DIR, "backtest_report.html"),
                             "Crybo Backtest Raporu")
    print(f"HTML rapor: {path}")
    _append_trades_csv(engine, 0)
    print(f"İşlem logu: {TRADES_CSV}")


# ---------------- MOD: paper / testnet (canlı döngü) ----------------
def run_live(cfg, duration_minutes=0, use_testnet=False):
    client = BinanceClient(api_key=cfg.api_key, api_secret=cfg.api_secret,
                           testnet=cfg.testnet)
    strategy = TrendRiderStrategy()
    engine = _make_engine(cfg)
    mode_name = "PAPER"
    if use_testnet:
        mode_name = "TESTNET" if cfg.testnet else "GERÇEK PARA"
    print(f"\n{mode_name} modu başladı | semboller: {', '.join(cfg.symbols)} | "
          f"mum: {cfg.interval} | bakiye: {cfg.starting_balance:,.0f} USDT")
    print("Durdurmak için Ctrl+C\n")

    last_candle_time = {}
    logged = 0
    current_day = datetime.now(timezone.utc).date()
    start = time.time()
    prices = {}

    try:
        while True:
            today = datetime.now(timezone.utc).date()
            if today != current_day:
                current_day = today
                engine.new_day(prices)
                print("— yeni gün: günlük limit sıfırlandı —")

            for sym in cfg.symbols:
                try:
                    candles = client.get_klines(sym, cfg.interval, limit=300)
                    price = client.get_price(sym)
                except BinanceError as e:
                    print(f"  [{sym}] veri hatası: {e}")
                    continue
                if not candles:
                    continue
                prices[sym] = price

                # Stop/TP her poll'da canlı fiyatla kontrol edilir
                closed = engine.check_stops(sym, price, price)
                if closed:
                    print(f"  [{sym}] KAPANDI @ {price:,.4f} | {closed.reason} | PnL {closed.pnl:+.2f}")

                # Sinyal sadece YENİ mum kapanınca üretilir (son mum hâlâ oluşuyor)
                last_open = candles[-1]["open_time"]
                if last_candle_time.get(sym) != last_open:
                    last_candle_time[sym] = last_open
                    signal = strategy.generate(candles[:-1], sym in engine.positions)
                    if signal.action == "buy":
                        pos = engine.open_position(sym, price, signal.stop_loss,
                                                   signal.take_profit, signal.reason, prices)
                        if pos:
                            print(f"  [{sym}] AL @ {price:,.4f} | miktar {pos.qty:.6f} | "
                                  f"SL {pos.stop_loss:,.4f} | TP {pos.take_profit:,.4f} | {pos.entry_reason}")
                            if use_testnet:
                                client.place_market_order(sym, "BUY", round(pos.qty, 6))
                    elif signal.action == "sell":
                        closed = engine.close_position(sym, price, signal.reason)
                        if closed:
                            print(f"  [{sym}] SAT @ {price:,.4f} | PnL {closed.pnl:+.2f} | {closed.reason}")
                            if use_testnet:
                                client.place_market_order(sym, "SELL", round(closed.qty, 6))

            eq = engine.record_equity(prices)
            engine.check_daily_limit(prices)
            logged = _append_trades_csv(engine, logged)
            open_str = ", ".join(engine.positions.keys()) or "yok"
            print(f"[{datetime.now(timezone.utc).strftime('%H:%M:%S')} UTC] "
                  f"öz kaynak {eq:,.2f} USDT | nakit {engine.balance:,.2f} | açık pozisyon: {open_str}"
                  + (" | DURDURULDU: " + engine.halt_reason if engine.trading_halted else ""))

            if duration_minutes and (time.time() - start) >= duration_minutes * 60:
                print(f"\n{duration_minutes} dakikalık süre doldu, kapatılıyor...")
                break
            time.sleep(cfg.poll_seconds)
    except KeyboardInterrupt:
        print("\nCtrl+C — bot durduruldu.")

    # Açık pozisyonları güncel fiyattan kapatıp raporla
    for sym in list(engine.positions.keys()):
        try:
            prices[sym] = client.get_price(sym)
        except BinanceError:
            pass
        engine.close_position(sym, prices.get(sym, engine.positions[sym].entry_price), "bot kapanışı")
    stats = engine.stats(prices)
    print_summary(stats, f"{mode_name} SONUCU")
    path = write_html_report(engine, stats, os.path.join(DATA_DIR, f"{mode_name.lower()}_report.html"),
                             f"Crybo {mode_name} Raporu")
    print(f"HTML rapor: {path}")
    print(f"İşlem logu: {TRADES_CSV}")


def main():
    parser = argparse.ArgumentParser(description="Crybo kripto botu")
    parser.add_argument("--mode", choices=["demo", "backtest", "paper", "testnet"],
                        default=None, help="çalışma modu (varsayılan: .env MODE veya paper)")
    parser.add_argument("--symbols", default=None, help="örn: BTCUSDT,ETHUSDT")
    parser.add_argument("--interval", default=None, help="mum aralığı: 1m 5m 15m 1h 4h 1d")
    parser.add_argument("--balance", type=float, default=None, help="başlangıç bakiyesi (USDT)")
    parser.add_argument("--days", type=int, default=None, help="backtest gün sayısı")
    parser.add_argument("--duration", type=int, default=0,
                        help="canlı modda çalışma süresi (dakika, 0=sonsuz)")
    args = parser.parse_args()

    cfg = Config()
    if args.mode:
        cfg.mode = args.mode
    if args.symbols:
        cfg.symbols = [s.strip().upper() for s in args.symbols.split(",") if s.strip()]
    if args.interval:
        cfg.interval = args.interval
    if args.balance:
        cfg.starting_balance = args.balance
    if args.days:
        cfg.backtest_days = args.days

    if cfg.mode == "demo":
        run_demo(cfg)
    elif cfg.mode == "backtest":
        run_backtest_mode(cfg)
    elif cfg.mode == "testnet":
        if not cfg.api_key or not cfg.api_secret:
            print("HATA: testnet modu için .env dosyasına BINANCE_API_KEY ve "
                  "BINANCE_API_SECRET eklemelisin (Binance Testnet'ten al).")
            sys.exit(1)
        if not cfg.testnet:
            # GERÇEK para koruması: yanlışlıkla gerçek hesapta işlem yapılmasın
            print("\n" + "=" * 56)
            print("  ⚠️  DİKKAT: BINANCE_TESTNET=false — bu GERÇEK Binance")
            print("  hesabında GERÇEK PARA ile işlem yapacak!")
            print("=" * 56)
            confirm = input("Devam etmek için 'GERCEK' yaz: ").strip()
            if confirm != "GERCEK":
                print("İptal edildi. Hiçbir işlem yapılmadı.")
                sys.exit(1)
        run_live(cfg, duration_minutes=args.duration, use_testnet=True)
    else:
        run_live(cfg, duration_minutes=args.duration, use_testnet=False)


if __name__ == "__main__":
    main()
