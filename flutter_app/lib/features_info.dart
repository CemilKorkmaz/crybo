/// Bilgi & Soru-Cevap API'leri.
import 'dart:convert';

import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> infoFeatures = [
  ApiFeature(
    id: 'opentdb',
    name: 'Genel Kültür Testi',
    category: kCatInfo,
    description: 'Open Trivia DB’den 5 çoktan seçmeli soru (İngilizce). Anahtar gerekmez.',
    endpoint: 'https://opentdb.com/api.php?amount=5&type=multiple',
    icon: Icons.quiz,
    run: _opentdb,
  ),
  ApiFeature(
    id: 'wikipedia',
    name: 'Rastgele Wikipedia',
    category: kCatInfo,
    description: 'İngilizce Wikipedia’dan rastgele bir sayfanın özeti.',
    endpoint: 'https://en.wikipedia.org/api/rest_v1/page/random/summary',
    icon: Icons.menu_book,
    run: _wikipedia,
  ),
  ApiFeature(
    id: 'openlibrary',
    name: 'Open Library: Flutter',
    category: kCatInfo,
    description: 'Open Library’de “flutter” araması — ilk 3 sonuç (yazar, yıl).',
    endpoint: 'https://openlibrary.org/search.json?q=flutter&limit=3',
    icon: Icons.library_books,
    run: _openlibrary,
  ),
  ApiFeature(
    id: 'itunes',
    name: 'iTunes: Tarkan',
    category: kCatInfo,
    description: 'iTunes Search API’de Tarkan şarkıları — ilk 5 sonuç (albüm, fiyat).',
    endpoint: 'https://itunes.apple.com/search?term=tarkan&entity=song&limit=5',
    icon: Icons.music_note,
    run: _itunes,
  ),
  ApiFeature(
    id: 'hackernews',
    name: 'Hacker News Top 20',
    category: kCatInfo,
    description: 'Hacker News’teki en popüler 20 haberin ID’leri (Firebase API).',
    endpoint: 'https://hacker-news.firebaseio.com/v0/topstories.json',
    icon: Icons.whatshot,
    run: _hackernews,
  ),
  ApiFeature(
    id: 'stackoverflow',
    name: 'Stack Overflow: Güncel',
    category: kCatInfo,
    description: 'Stack Overflow’da en son hareketlenen 5 soru. Anahtar gerekmez.',
    endpoint:
        'https://api.stackexchange.com/2.3/questions?order=desc&sort=activity&site=stackoverflow&pagesize=5',
    icon: Icons.forum,
    run: _stackoverflow,
  ),
];

Future<String> _opentdb() =>
    apiJsonPretty('https://opentdb.com/api.php?amount=5&type=multiple');

Future<String> _wikipedia() => apiJsonPretty(
    'https://en.wikipedia.org/api/rest_v1/page/random/summary');

Future<String> _openlibrary() =>
    apiJsonPretty('https://openlibrary.org/search.json?q=flutter&limit=3');

Future<String> _itunes() => apiJsonPretty(
    'https://itunes.apple.com/search?term=tarkan&entity=song&limit=5');

Future<String> _hackernews() async {
  final data =
      await apiGet('https://hacker-news.firebaseio.com/v0/topstories.json');
  final ids = (data as List<dynamic>).take(20).toList();
  return const JsonEncoder.withIndent('  ').convert({'top_20_ids': ids});
}

Future<String> _stackoverflow() => apiJsonPretty(
    'https://api.stackexchange.com/2.3/questions?order=desc&sort=activity&site=stackoverflow&pagesize=5');
