/// Hava & Zaman API'leri (Open-Meteo, WorldTime, Aladhan).
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> weatherFeatures = [
  ApiFeature(
    id: 'weather_yalikavak',
    name: 'Yalıkavak Hava Durumu',
    category: kCatWeather,
    description: 'Yalıkavak (Bodrum) için anlık sıcaklık, rüzgâr, yön. Open-Meteo — anahtar gerekmez.',
    endpoint:
        'https://api.open-meteo.com/v1/forecast?latitude=37.11&longitude=27.28&current_weather=true',
    icon: Icons.wb_sunny,
    run: _weatherYalikavak,
  ),
  ApiFeature(
    id: 'weather_istanbul',
    name: 'İstanbul Hava Durumu',
    category: kCatWeather,
    description: 'İstanbul için anlık sıcaklık, rüzgâr, yön. Open-Meteo — anahtar gerekmez.',
    endpoint:
        'https://api.open-meteo.com/v1/forecast?latitude=41.01&longitude=28.97&current_weather=true',
    icon: Icons.location_city,
    run: _weatherIstanbul,
  ),
  ApiFeature(
    id: 'worldtime',
    name: 'İstanbul Saati',
    category: kCatWeather,
    description: 'Europe/Istanbul zaman diliminde anlık UTC ofseti ve tarih. Anahtar gerekmez.',
    endpoint: 'https://worldtimeapi.org/api/timezone/Europe/Istanbul',
    icon: Icons.schedule,
    run: _worldtime,
  ),
  ApiFeature(
    id: 'aladhan',
    name: 'Namaz Vakitleri (Bodrum)',
    category: kCatWeather,
    description: 'Bodrum için bugünün namaz vakitleri. Aladhan API — anahtar gerekmez.',
    endpoint:
        'https://api.aladhan.com/v1/timingsByCity?city=Bodrum&country=Turkey&method=13',
    icon: Icons.nightlight,
    run: _aladhan,
  ),
];

Future<String> _weatherYalikavak() => apiJsonPretty(
    'https://api.open-meteo.com/v1/forecast?latitude=37.11&longitude=27.28&current_weather=true');

Future<String> _weatherIstanbul() => apiJsonPretty(
    'https://api.open-meteo.com/v1/forecast?latitude=41.01&longitude=28.97&current_weather=true');

Future<String> _worldtime() =>
    apiJsonPretty('https://worldtimeapi.org/api/timezone/Europe/Istanbul');

Future<String> _aladhan() => apiJsonPretty(
    'https://api.aladhan.com/v1/timingsByCity?city=Bodrum&country=Turkey&method=13');
