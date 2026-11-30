# CRYBO RUN — Reklam Oyunu 🏃

> "Reklamlarda çıkan videoların başarısızlığından sıkıldınız mı?"
> — Reklam Oyunları, Instagram

Tall Man Run tarzı arcade koşu + kart birleştirme. Reklamlarla dalga geçen,
bizim reklamımızı da yapan sahte oyun.

## Oynanış

- Ekrana dokun: **zıpla** (havada bir kez daha = çift zıplama)
- **Kırmızı mumlar** ve **Korku Kuşu**'ndan kaç
- Her **8 coin** → bir tier büyürsün (en fazla 5 tier, görsel olarak büyür)
- Her **10 coin** → rastgele kart düşer
- Kart Atölyesi'nde aynı seviyeden **3 kartı birleştir** → üst seviye kalıcı bonus:
  | Kart | Etki |
  |---|---|
  | 🟢 Zıplama Yayı | Zıplama gücü +%8 / seviye |
  | 🔴 Mıknatıs | Coin çekim yarıçapı +30 / seviye |
  | 🟡 Coin Değeri | Her coin +1 değer / seviye |
  | 🔵 Başlangıç Boyutu | Başlangıç tieri +1 / seviye |

- Rekor, cüzdan, kartlar cihazda saklanır (shared_preferences)

## Kurulum

```bash
cd reklam_oyunu
flutter pub get
flutter run
```

APK: hazır `game-v*` tag'i push'lanınca GitHub Actions derler → Releases.

## Notlar

- Bağımlılık yok (sadece shared_preferences) — her şey saf Flutter çizimi
- "Reklam" banner'ı kasıtlıdır; fareyi üstüne koyma, zaten hiçbir şey olmuyor
