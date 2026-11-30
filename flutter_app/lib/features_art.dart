/// Sanat & Müze API'leri: Art Institute of Chicago, Metropolitan Museum.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> artFeatures = [
  ApiFeature(
    id: 'artic',
    name: 'Art Institute of Chicago',
    category: kCatArt,
    description: 'Chicago Sanat Enstitüsü koleksiyonundan 3 eser (sanatçı, dönem, teknik).',
    endpoint: 'https://api.artic.edu/api/v1/artworks?limit=3',
    icon: Icons.museum,
    run: _artic,
  ),
  ApiFeature(
    id: 'met_search',
    name: 'Met Müzesi: “Flower”',
    category: kCatArt,
    description: 'Metropolitan Museum’da “flower” araması — görseli olan eser ID’leri.',
    endpoint:
        'https://collectionapi.metmuseum.org/public/collection/v1/search?q=flower&hasImages=true',
    icon: Icons.account_balance,
    run: _met,
  ),
];

Future<String> _artic() =>
    apiJsonPretty('https://api.artic.edu/api/v1/artworks?limit=3');

Future<String> _met() => apiJsonPretty(
    'https://collectionapi.metmuseum.org/public/collection/v1/search?q=flower&hasImages=true');
