/// Ortak veri modeli + kategori sabitleri.
import 'package:flutter/material.dart';

enum FeatureKind { json, text, image }

const String kCatCrypto = 'Kripto & Finans';
const String kCatWeather = 'Hava & Zaman';
const String kCatFun = 'Eğlence';
const String kCatInfo = 'Bilgi & Soru-Cevap';
const String kCatTech = 'Teknoloji';
const String kCatFood = 'Yemek & İçecek';
const String kCatSpace = 'Uzay';
const String kCatArt = 'Sanat';
const String kCatMisc = 'Genel';

const List<String> kCategories = [
  kCatCrypto,
  kCatWeather,
  kCatFun,
  kCatInfo,
  kCatTech,
  kCatFood,
  kCatSpace,
  kCatArt,
  kCatMisc,
];

const String kSourceRepo = 'https://github.com/public-apis/public-apis';

/// public-apis listesindeki tek bir API'yi temsil eder.
/// [run] çağrıldığında canlı veriyi çeker; FeatureKind'a göre ekranda
/// JSON/metin ya da resim olarak gösterilir.
class ApiFeature {
  final String id;
  final String name;
  final String category;
  final String description;
  final String endpoint;
  final IconData icon;
  final FeatureKind kind;
  final Future<String> Function() run;

  const ApiFeature({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.endpoint,
    required this.icon,
    this.kind = FeatureKind.json,
    required this.run,
  });
}
