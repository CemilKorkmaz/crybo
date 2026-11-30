/// Genel API'ler: ülke bilgisi, yaş/cinsiyet tahmini, IP konumu.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> miscFeatures = [
  ApiFeature(
    id: 'country_turkey',
    name: 'Türkiye Hakkında',
    category: kCatMisc,
    description: 'REST Countries’ten Türkiye: başkent, nüfus, para birimi. Anahtar gerekmez.',
    endpoint:
        'https://restcountries.com/v3.1/name/turkey?fields=name,capital,population,currencies',
    icon: Icons.flag,
    run: _country,
  ),
  ApiFeature(
    id: 'agify',
    name: 'Yaş Tahmini: “Cemil”',
    category: kCatMisc,
    description: 'Agify, isme göre ortalama yaş tahmini yapar. Anahtar gerekmez.',
    endpoint: 'https://api.agify.io/?name=cemil',
    icon: Icons.cake,
    run: _agify,
  ),
  ApiFeature(
    id: 'genderize',
    name: 'Cinsiyet Tahmini: “Cemil”',
    category: kCatMisc,
    description: 'Genderize, isme göre cinsiyet olasılığı verir. Anahtar gerekmez.',
    endpoint: 'https://api.genderize.io/?name=cemil',
    icon: Icons.wc,
    run: _genderize,
  ),
  ApiFeature(
    id: 'ipapi',
    name: 'IP Konumum',
    category: kCatMisc,
    description: 'ipapi.co ile cihazının IP’sinden konum/şehir/İSS bilgisi.',
    endpoint: 'https://ipapi.co/json/',
    icon: Icons.language,
    run: _ipapi,
  ),
];

Future<String> _country() => apiJsonPretty(
    'https://restcountries.com/v3.1/name/turkey?fields=name,capital,population,currencies');

Future<String> _agify() => apiJsonPretty('https://api.agify.io/?name=cemil');

Future<String> _genderize() => apiJsonPretty('https://api.genderize.io/?name=cemil');

Future<String> _ipapi() => apiJsonPretty('https://ipapi.co/json/');
