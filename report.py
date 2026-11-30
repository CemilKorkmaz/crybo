"""Performans raporu: terminal özeti + HTML rapor (equity grafiği dahil)."""
import os
from datetime import datetime, timezone


def print_summary(stats, title="SONUÇ"):
    pf = stats["profit_factor"]
    pf_str = "∞" if pf == float("inf") else f"{pf:.2f}"
    print(f"\n{'=' * 56}\n  {title}\n{'=' * 56}")
    print(f"  Başlangıç bakiyesi : {stats['starting_equity']:,.2f} USDT")
    print(f"  Bitiş bakiyesi     : {stats['final_equity']:,.2f} USDT")
    print(f"  Toplam getiri      : {stats['total_return_pct']:+.2f}%")
    print(f"  Kapanan işlem      : {stats['num_trades']}")
    print(f"  Kazanma oranı      : {stats['win_rate_pct']:.1f}%")
    print(f"  Profit factor      : {pf_str}")
    print(f"  Max drawdown       : {stats['max_drawdown_pct']:.2f}%")
    print(f"  En iyi işlem       : {stats['best_trade']:+.2f} USDT")
    print(f"  En kötü işlem      : {stats['worst_trade']:+.2f} USDT")
    print(f"{'=' * 56}\n")


def _svg_equity_curve(equity_history, starting, width=920, height=300):
    if len(equity_history) < 2:
        return "<p>Yeterli veri yok.</p>"
    lo = min(min(equity_history), starting)
    hi = max(max(equity_history), starting)
    if hi == lo:
        hi = lo + 1
    pad = (hi - lo) * 0.08
    lo, hi = lo - pad, hi + pad

    def x(i):
        return i / (len(equity_history) - 1) * width

    def y(v):
        return height - (v - lo) / (hi - lo) * height

    points = " ".join(f"{x(i):.1f},{y(v):.1f}" for i, v in enumerate(equity_history))
    start_y = y(starting)
    return f"""
    <svg width="{width}" height="{height}" style="background:#0d1117;border-radius:8px">
      <line x1="0" y1="{start_y:.1f}" x2="{width}" y2="{start_y:.1f}"
            stroke="#8b949e" stroke-dasharray="5,4" stroke-width="1"/>
      <polyline points="{points}" fill="none" stroke="#58a6ff" stroke-width="2"/>
      <text x="8" y="{start_y - 6:.1f}" fill="#8b949e" font-size="11">başlangıç {starting:,.0f}</text>
    </svg>"""


def write_html_report(engine, stats, path, title="Crybo Raporu"):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    rows = ""
    for t in engine.trades:
        color = "#3fb950" if t.pnl > 0 else ("#f85149" if t.side == "SELL" else "#8b949e")
        pnl = f"{t.pnl:+.2f}" if t.side == "SELL" else "—"
        rows += (
            f"<tr><td>{t.time}</td><td>{t.symbol}</td><td>{t.side}</td>"
            f"<td>{t.qty:.6f}</td><td>{t.price:,.4f}</td><td>{t.fee:.2f}</td>"
            f'<td style="color:{color}">{pnl}</td><td>{t.reason}</td></tr>'
        )
    pf = stats["profit_factor"]
    pf_str = "∞" if pf == float("inf") else f"{pf:.2f}"
    html = f"""<!DOCTYPE html>
<html lang="tr"><head><meta charset="utf-8">
<title>{title}</title>
<style>
  body {{ font-family: -apple-system, 'Segoe UI', sans-serif; background:#010409; color:#e6edf3; margin:32px; }}
  h1 {{ font-size:22px; }} .cards {{ display:flex; gap:12px; flex-wrap:wrap; margin:16px 0; }}
  .card {{ background:#0d1117; border:1px solid #30363d; border-radius:8px; padding:12px 18px; min-width:130px; }}
  .card b {{ font-size:20px; display:block; }} .card span {{ color:#8b949e; font-size:12px; }}
  table {{ border-collapse:collapse; width:100%; font-size:13px; }}
  th, td {{ border:1px solid #30363d; padding:6px 10px; text-align:left; }}
  th {{ background:#161b22; }}
</style></head><body>
<h1>{title} — {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M UTC')}</h1>
<div class="cards">
  <div class="card"><span>Bitiş bakiyesi</span><b>{stats['final_equity']:,.2f} USDT</b></div>
  <div class="card"><span>Toplam getiri</span><b>{stats['total_return_pct']:+.2f}%</b></div>
  <div class="card"><span>İşlem sayısı</span><b>{stats['num_trades']}</b></div>
  <div class="card"><span>Kazanma oranı</span><b>{stats['win_rate_pct']:.1f}%</b></div>
  <div class="card"><span>Profit factor</span><b>{pf_str}</b></div>
  <div class="card"><span>Max drawdown</span><b>{stats['max_drawdown_pct']:.2f}%</b></div>
</div>
<h3>Öz kaynak (Equity) Grafiği</h3>
{_svg_equity_curve(engine.equity_history, stats['starting_equity'])}
<h3>İşlemler</h3>
<table><tr><th>Zaman</th><th>Sembol</th><th>Yön</th><th>Miktar</th><th>Fiyat</th>
<th>Komisyon</th><th>PnL (USDT)</th><th>Sebep</th></tr>{rows}</table>
</body></html>"""
    with open(path, "w", encoding="utf-8") as f:
        f.write(html)
    return path
