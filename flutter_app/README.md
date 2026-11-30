# API Cümbüşü 🎉

`public-apis/public-apis` listesindeki **ücretsiz ve API anahtarı gerektirmeyen**
API'lerin canlı vitrini. Tek uygulamada **39 API** — kripto fiyattan ISS'in
konumuna, rastgele köpek fotoğrafından namaz vakitlerine.

## Özellikler

- 🔍 Arama + kategori filtreleme
- ⚡ Tek dokunuşla canlı API çağrısı (veri telefonundan doğrudan API'ye gider)
- ❤️ Favoriler (cihazda saklanır)
- 📋 Endpoint'i panoya kopyalama
- 🌙 Koyu tema, Material 3
- ❌ Hata durumunda anlaşılır hata kartı + "Tekrar dene"

## Çalıştırma

Flutter **3.22+** önerilir:

```bash
cd flutter_app
flutter pub get
flutter run          # bağlı cihaz/emülatör
```

APK almak için:

```bash
flutter build apk --release
```

## Yapı

| Dosya | Görev |
|---|---|
| `lib/main.dart` | Uygulama girişi, tema |
| `lib/api_client.dart` | HTTP katmanı (timeout, hata yönetimi) |
| `lib/models.dart` | `ApiFeature` modeli, kategori sabitleri |
| `lib/features*.dart` | Her biri bir kategorinin API tanımları |
| `lib/features.dart` | Tüm listelerin birleşimi (`kAllFeatures`) |
| `lib/home_screen.dart` | Keşfet / Favoriler / Hakkında sekmeleri |
| `lib/feature_screen.dart` | Tek API'nin çalışma ekranı (JSON/metin/görsel) |
| `lib/favorites.dart` | Favori kalıcılığı (shared_preferences) |

## Yeni API eklemek

`features_*.dart` dosyalarından birine (ya da yeni bir kategoriye) bir
`ApiFeature` ekle; `features.dart`'taki listeye dahil et. Hepsi bu.

## Notlar

- API'ler üçüncü tarafa aittir; rate limit / kesinti yaşanabilir.
- NASA kartı `DEMO_KEY` kullanır (sınırlı). Kendi ücretsiz anahtarını
  [api.nasa.gov](https://api.nasa.gov) adresinden alıp `features_space.dart`
  içine yapıştırabilirsin.
- Bazı ağlarda (TR dahil) bazı API'lere erişim engelli olabilir; hata kartı görürsün.
- Veriler gerçek zamanlıdır ve garanti edilmez.
