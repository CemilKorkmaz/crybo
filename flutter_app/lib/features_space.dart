/// Uzay API'leri: ISS konumu, SpaceX roketleri, NASA APOD.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> spaceFeatures = [
  ApiFeature(
    id: 'iss_now',
    name: 'ISS Şu An Nerede?',
    category: kCatSpace,
    description: 'Uluslararası Uzay İstasyonu’nun anlık konumu, irtifa ve hızı (wheretheiss.at).',
    endpoint: 'https://api.wheretheiss.at/v1/satellites/25544',
    icon: Icons.satellite_alt,
    run: _iss,
  ),
  ApiFeature(
    id: 'spacex_rockets',
    name: 'SpaceX Roketleri',
    category: kCatSpace,
    description: 'SpaceX filosundaki tüm roketler (maliyet, başarı oranı, motor).',
    endpoint: 'https://api.spacexdata.com/v4/rockets',
    icon: Icons.rocket_launch,
    run: _spacex,
  ),
  ApiFeature(
    id: 'nasa_apod',
    name: 'NASA Günün Fotoğrafı',
    category: kCatSpace,
    description: 'NASA Astronomy Picture of the Day — DEMO_KEY ile (sınırlı istek). Aşılırsa hata kartı gösterir.',
    endpoint: 'https://api.nasa.gov/planetary/apod?api_key=DEMO_KEY',
    icon: Icons.public,
    run: _nasa,
  ),
];

Future<String> _iss() =>
    apiJsonPretty('https://api.wheretheiss.at/v1/satellites/25544');

Future<String> _spacex() =>
    apiJsonPretty('https://api.spacexdata.com/v4/rockets');

Future<String> _nasa() =>
    apiJsonPretty('https://api.nasa.gov/planetary/apod?api_key=DEMO_KEY');
