# CROWD RUN — Reklam Oyunu 🏃‍♂️🏃‍♀️

> "Reklamlarda çıkan videoların başarısızlığından sıkıldınız mı?"
> — Reklam Oyunları, Instagram

Crowd City / Mob Control tarzı perspektifli **kalabalık koşusu**.
Okyanus üstünde pembe yol, mavi insan ordusu, "+40" kapıları, dikenler.

## Oynanış

- Parmağınla **sola/sağa sürükle**: kalabalığı yönlendir
- 🔵 **Mavi kapı**: `+N` kalabalığa eklenir
- 🟡 **Altın kapı**: kalabalığın `x2` olur
- 🔴 **Kırmızı kapı**: kalabalığın `%N`'i gider
- ⛔ **Dikenli bariyer**: boş tarafa kaç — `~%30` kalabalık kaybedersin
- 🪙 Coin topla, mesafe rekoru kır
- Kalabalık **sıfıra inerse oyun biter**

## Kurulum

```bash
cd reklam_oyunu
flutter pub get
flutter run
```

APK: `game-v*` tag'i push'lanınca GitHub Actions derler → Releases.
v2.0.0 aynı paket adıyla (`com.cemilkorkmaz.crybo_run`) eski sürümün üstüne kurulur.
