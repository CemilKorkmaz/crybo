/// Teknoloji API'leri: GitHub, JSONPlaceholder, DummyJSON, RandomUser.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> techFeatures = [
  ApiFeature(
    id: 'github_cemilkorkmaz',
    name: 'GitHub: CemilKorkmaz',
    category: kCatTech,
    description: 'GitHub’da CemilKorkmaz kullanıcı profili (repo sahibi) — canlı.',
    endpoint: 'https://api.github.com/users/CemilKorkmaz',
    icon: Icons.code,
    run: _github,
  ),
  ApiFeature(
    id: 'jsonplaceholder',
    name: 'JSONPlaceholder Yazılar',
    category: kCatTech,
    description: 'Sahte REST servisinden 5 örnek blog yazısı. Test için birebir.',
    endpoint: 'https://jsonplaceholder.typicode.com/posts?_limit=5',
    icon: Icons.dns,
    run: _placeholder,
  ),
  ApiFeature(
    id: 'dummyjson',
    name: 'DummyJSON Ürünler',
    category: kCatTech,
    description: 'DummyJSON’dan 5 sahte ürün (fiyat, stok, puan).',
    endpoint: 'https://dummyjson.com/products?limit=5',
    icon: Icons.shopping_bag,
    run: _dummyjson,
  ),
  ApiFeature(
    id: 'randomuser',
    name: 'Rastgele İnsan',
    category: kCatTech,
    description: 'RandomUser API’den rastgele bir kişi kartı (ad, e-posta, ülke).',
    endpoint: 'https://randomuser.me/api/?results=1',
    icon: Icons.person,
    run: _randomuser,
  ),
];

Future<String> _github() =>
    apiJsonPretty('https://api.github.com/users/CemilKorkmaz');

Future<String> _placeholder() =>
    apiJsonPretty('https://jsonplaceholder.typicode.com/posts?_limit=5');

Future<String> _dummyjson() =>
    apiJsonPretty('https://dummyjson.com/products?limit=5');

Future<String> _randomuser() =>
    apiJsonPretty('https://randomuser.me/api/?results=1');
