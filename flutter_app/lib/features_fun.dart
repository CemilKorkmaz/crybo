/// Eğlence API'leri: şakalar, köpekler, kediler, resimler, alıntılar.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> funFeatures = [
  ApiFeature(
    id: 'jokeapi',
    name: 'Şaka Makinesi',
    category: kCatFun,
    description: 'JokeAPI’den rastgele (güvenli mod) tek parça ya da çift parça şaka.',
    endpoint: 'https://v2.jokeapi.dev/joke/Any?safe-mode',
    icon: Icons.sentiment_very_satisfied,
    run: _joke,
  ),
  ApiFeature(
    id: 'dog_ceo',
    name: 'Rastgele Köpek',
    category: kCatFun,
    description: 'Dog CEO API’den rastgele bir köpek fotoğrafı.',
    endpoint: 'https://dog.ceo/api/breeds/image/random',
    icon: Icons.pets,
    kind: FeatureKind.image,
    run: _dog,
  ),
  ApiFeature(
    id: 'catfact',
    name: 'Kedi Gerçeği',
    category: kCatFun,
    description: 'catfact.ninja’den rastgele ilginç bir kedi gerçeği.',
    endpoint: 'https://catfact.ninja/fact',
    icon: Icons.catching_pokemon,
    run: _catfact,
  ),
  ApiFeature(
    id: 'yesno',
    name: 'Evet mi / Hayır mı?',
    category: kCatFun,
    description: 'yesno.wtf ile kararsızlığını çöz: evet ya da hayır (GIF’li).',
    endpoint: 'https://yesno.wtf/api',
    icon: Icons.help_outline,
    kind: FeatureKind.image,
    run: _yesno,
  ),
  ApiFeature(
    id: 'uselessfact',
    name: 'İşe Yaramaz Gerçek',
    category: kCatFun,
    description: 'uselessfacts API’den rastgele işe yaramaz ama eğlenceli bir bilgi.',
    endpoint: 'https://uselessfacts.jsph.pl/random.json?language=en',
    icon: Icons.lightbulb,
    run: _uselessfact,
  ),
  ApiFeature(
    id: 'advice',
    name: 'Günün Tavsiyesi',
    category: kCatFun,
    description: 'Advice Slip API’den rastgele bir hayat tavsiyesi.',
    endpoint: 'https://api.adviceslip.com/advice',
    icon: Icons.spa,
    run: _advice,
  ),
  ApiFeature(
    id: 'zenquote',
    name: 'Zen Alıntısı',
    category: kCatFun,
    description: 'ZenQuotes’tan rastgele ilham verici bir alıntı.',
    endpoint: 'https://zenquotes.io/api/random',
    icon: Icons.format_quote,
    run: _zenquote,
  ),
  ApiFeature(
    id: 'numbersapi',
    name: 'Sayı Ansiklopedisi',
    category: kCatFun,
    description: 'numbersapi’den rastgele bir sayının tarihi/trivia’sı (düz metin).',
    endpoint: 'https://numbersapi.com/random/trivia',
    icon: Icons.numbers,
    kind: FeatureKind.text,
    run: _numbersapi,
  ),
];

Future<String> _joke() => apiJsonPretty('https://v2.jokeapi.dev/joke/Any?safe-mode');

Future<String> _dog() async {
  final data = await apiGet('https://dog.ceo/api/breeds/image/random');
  if (data is Map && data['message'] != null) return data['message'].toString();
  throw ApiException('Köpek verisi beklenmedik formatta geldi.');
}

Future<String> _catfact() => apiJsonPretty('https://catfact.ninja/fact');

Future<String> _yesno() async {
  final data = await apiGet('https://yesno.wtf/api');
  if (data is Map && data['image'] != null) return data['image'].toString();
  throw ApiException('YesNo verisi beklenmedik formatta geldi.');
}

Future<String> _uselessfact() =>
    apiJsonPretty('https://uselessfacts.jsph.pl/random.json?language=en');

Future<String> _advice() => apiJsonPretty('https://api.adviceslip.com/advice');

Future<String> _zenquote() => apiJsonPretty('https://zenquotes.io/api/random');

Future<String> _numbersapi() => apiJsonPretty('https://numbersapi.com/random/trivia');
