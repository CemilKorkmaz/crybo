# Crybo — Binance Kripto İşlem Botu

Binance üzerinde çalışan, önce **deneme parasıyla (paper trading)** kendini test eden
bir kripto al-sat botu. Strateji: **EMA kesişimi + RSI filtresi + ATR stop/TP**,
risk yönetimi: **işlem başına %1 risk, günlük %3 zarar limiti**.

> ⚠️ **Bu bir yatırım tavsiyesi değildir.** Kripto piyasası çok risklidir.
> Bot önce mutlaka paper/testnet modunda günlerce test edilmeli, gerçek para
> ancak sistemin tutarlı çalıştığı görüldükten sonra ve kaybedebileceğin
> küçük bir tutarla kullanılmalıdır.

---

## 1. Kurulum

```bash
git clone https://github.com/CemilKorkmaz/crybo.git
cd crybo
pip install -r requirements.txt
```

Python 3.9+ gerekir. Başka bağımlılık yok (indikatörler saf Python).

## 2. Hızlı başlangıç (internetsiz, 10 saniye)

```bash
python bot.py --mode demo
```

Sentetik veriyle strateji test edilir, terminal özeti + `data/demo_report.html`
raporu üretilir. Botun çalıştığını görmek için ilk komut bu.

## 3. Gerçek veriyle backtest

```bash
python bot.py --mode backtest --days 30
```

Binance'in **herkese açık** geçmiş verisini çeker (API anahtarı gerekmez),
son 30 günü simüle eder. Çıktı: getiri, kazanma oranı, profit factor,
max drawdown + HTML rapor (`data/backtest_report.html`).

## 4. Paper trading (canlı veri, sanal para) — ana test modu

```bash
python bot.py --mode paper
python bot.py --mode paper --duration 120   # 2 saat çalışıp raporlasın
```

- Binance'den **canlı fiyatları** çeker ama emir göndermez.
- Sanal bakiyeyle al-sat yapar; komisyon (%0.1) ve slippage dahil gerçekçi simülasyon.
- **API anahtarı gerekmez.** İşlemler `data/trades.csv` dosyasına yazılır.
- Durdurmak için `Ctrl+C` — kapanışta özet rapor basar.

Birkaç gün çalıştırıp `data/paper_report.html` ve `data/trades.csv` üzerinden
kâr/zarar durumunu inceleyebilirsin.

## 5. Testnet (gerçek emir, sahte para) — isteğe bağlı

Paper trading'de tutarlı sonuçlar aldıktan sonra, emir gönderme akışını da
test etmek istersen Binance Testnet kullanılabilir:

1. [testnet.binance.vision](https://testnet.binance.vision) adresine git,
   GitHub hesabınla giriş yap.
2. **API Management** → **Create API** → sadece **Spot** izni açık olsun.
   **Çekim (withdraw) iznini ASLA açma!**
3. Anahtarları `.env` dosyasına yaz:

```bash
cp .env.example .env
```

Sonra `.env` dosyasını açıp şu satırları doldur:

```
BINANCE_API_KEY=buraya_api_keyini_yaz
BINANCE_API_SECRET=buraya_gizli_anahtarini_yaz
BINANCE_TESTNET=true
```

4. Çalıştır:

```bash
python bot.py --mode testnet
```

> ⚠️ **Kritik:** Anahtarları **testnet.binance.vision** adresinden almalısın.
> Gerçek Binance hesabından (binance.com) alınan anahtarlar testnet'te
> çalışmaz. `BINANCE_TESTNET=false` yaparsan bot **gerçek para** ile işlem
> yapar — bot bu durumda senden onay ister ama yine de dikkatli ol.
> Anahtarları kimseyle paylaşma, `.env` dosyasını git'e ekleme.

> 🔑 API anahtarlarını **asla** kimseyle (ben dahil) paylaşma ve git'e ekleme.
> `.env` dosyası `.gitignore`'da zaten.

## 6. Ayarlar (`.env` veya komut satırı)

| Ayar | Varsayılan | Açıklama |
|---|---|---|
| `MODE` | `paper` | `demo` / `backtest` / `paper` / `testnet` |
| `SYMBOLS` | `BTCUSDT,ETHUSDT,SOLUSDT` | İşlem yapılacak pariteler |
| `INTERVAL` | `15m` | Mum aralığı: `1m 5m 15m 1h 4h 1d` |
| `STARTING_BALANCE` | `10000` | Sanal başlangıç bakiyesi (USDT) |
| `RISK_PER_TRADE` | `0.01` | İşlem başına risk oranı (%1) |
| `MAX_POSITION_PCT` | `0.25` | Tek pozisyonun bakiyedeki max payı (%25) |
| `DAILY_LOSS_LIMIT` | `0.03` | Günlük max zarar (%3) → gün içi durur |
| `POLL_SECONDS` | `30` | Canlı döngü kontrol aralığı |
| `BACKTEST_DAYS` | `30` | Backtest geçmişi (gün) |

Komut satırından da verilebilir: `--symbols BTCUSDT --interval 1h --balance 5000`

## 7. Strateji nasıl çalışır?

**Giriş (AL):**
- EMA(9), EMA(21)'i yukarı keser
- RSI 35–75 aralığında (aşırı alım/satım değil)
- Fiyat EMA(21) üstünde ve EMA(21) eğimi yukarı (trend filtresi)

**Çıkış (SAT):**
- Fiyat EMA(21) altına düşer veya EMA(9) aşağı keser
- RSI ≥ 78 (aşırı alım — kârı al)
- Stop-loss: giriş − 2×ATR | Take-profit: giriş + 3×ATR (1:1.5 risk/ödül)

**Risk yönetimi:**
- Pozisyon büyüklüğü, stop mesafesine göre hesaplanır (işlem başına %1 risk)
- Tek pozisyon bakiyenin %25'ini geçemez
- Günlük zarar %3'e ulaşırsa bot o gün yeni işlem açmaz
- Sadece long (spot), **kaldıraç yok**

## 8. Proje yapısı

```
bot.py            Ana program (demo / backtest / paper / testnet)
config.py         .env'den ayar okuma
binance_client.py Binance REST istemcisi (veri + testnet emirleri)
indicators.py     EMA, RSI, ATR (saf Python)
strategy.py       Trend Rider stratejisi
paper_engine.py   Sanal işlem motoru (komisyon + slippage)
backtest.py       Geçmiş veriyle simülasyon
report.py         Terminal özeti + HTML rapor (equity grafiği)
demo_data.py      Sentetik veri üretici (internetsiz test)
tests/            Birim testler (20 test)
data/             trades.csv + HTML raporlar (git'e girmez)
```

## 9. Testler

```bash
python -m unittest discover -s tests -v
```

## 10. Önerilen test planı

1. `python bot.py --mode demo` — bot çalışıyor mu?
2. `python bot.py --mode backtest --days 90` — 90 günlük geçmişte nasıl?
3. `python bot.py --mode paper` — birkaç gün canlı paper trading
4. Sonuçlar tutarlıysa → testnet'te gerçek emir akışını dene
5. Hâlâ tutarlıysa → **küçük** gerçek tutarla, kaldıraçsız, spot'ta başla

Her adımda `data/` altındaki raporları incele. Stratejiyi değiştirmek istersen
`strategy.py` içindeki parametreleri (EMA periyotları, RSI bantları, ATR
çarpanları) ayarlayıp backtest ile karşılaştırabilirsin.

## 📱 CRYBO RUN — Reklam Oyunu (reklam_oyunu/)

Reklam parody'si arcade koşu + kart birleştirme oyunu. Kırmızı mumlar ve
Korku Kuşu'ndan kaç, coin topla, karakterin büyüsün, kartları birleştirip
güçlen. Hazır APK: Releases sayfasında `game-v*` etiketli sürüm.

```bash
cd reklam_oyunu && flutter pub get && flutter run
```

Detaylar: [reklam_oyunu/README.md](reklam_oyunu/README.md)
