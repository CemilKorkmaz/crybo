/// Yemek & İçecek API'leri: TheMealDB, TheCocktailDB, Open Food Facts.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> foodFeatures = [
  ApiFeature(
    id: 'mealdb',
    name: 'Rastgele Yemek',
    category: kCatFood,
    description: 'TheMealDB’den rastgele bir tarif (malzemeler, ölçüler, YouTube linki).',
    endpoint: 'https://www.themealdb.com/api/json/v1/1/random.php',
    icon: Icons.restaurant,
    run: _meal,
  ),
  ApiFeature(
    id: 'cocktaildb',
    name: 'Rastgele Kokteyl',
    category: kCatFood,
    description: 'TheCocktailDB’den rastgele bir kokteyl tarifi.',
    endpoint: 'https://www.thecocktaildb.com/api/json/v1/1/random.php',
    icon: Icons.local_bar,
    run: _cocktail,
  ),
  ApiFeature(
    id: 'openfoodfacts',
    name: 'Open Food Facts: Nutella',
    category: kCatFood,
    description: 'Open Food Facts’ta “nutella” arama sonucu — ilk 3 ürün (barkod, besin değerleri).',
    endpoint:
        'https://world.openfoodfacts.org/cgi/search.pl?search_terms=nutella&page_size=3&json=1',
    icon: Icons.fastfood,
    run: _foodfacts,
  ),
];

Future<String> _meal() =>
    apiJsonPretty('https://www.themealdb.com/api/json/v1/1/random.php');

Future<String> _cocktail() =>
    apiJsonPretty('https://www.thecocktaildb.com/api/json/v1/1/random.php');

Future<String> _foodfacts() => apiJsonPretty(
    'https://world.openfoodfacts.org/cgi/search.pl?search_terms=nutella&page_size=3&json=1');
