/// Kripto & Finans API'leri — Crybo botuyla aynı konu.
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'models.dart';

const List<ApiFeature> cryptoFeatures = [
  ApiFeature(
    id: 'coingecko',
    name: 'CoinGecko Fiyatlar',
    category: kCatCrypto,
    description: 'BTC, ETH, SOL için USD ve TRY fiyatları + 24s değişim yüzdesi. Anahtar gerekmez.',
    endpoint:
        'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana&vs_currencies=usd,try&include_24hr_change=true',
    icon: Icons.currency_bitcoin,
    run: _coingecko,
  ),
  ApiFeature(
    id: 'coinpaprika',
    name: 'Coinpaprika BTC',
    category: kCatCrypto,
    description: 'Coinpaprika’dan BTC-Bitcoin detaylı ticker (hacim, arz, ATH). Anahtar gerekmez.',
    endpoint: 'https://api.coinpaprika.com/v1/tickers/btc-bitcoin',
    icon: Icons.pie_chart,
    run: _coinpaprika,
  ),
  ApiFeature(
    id: 'binance_24h',
    name: 'Binance 24s Ticker',
    category: kCatCrypto,
    description: 'Binance’ten BTCUSDT için 24 saatlik istatistik. Crybo botunun canlı kaynağı.',
    endpoint: 'https://api.binance.com/api/v3/ticker/24hr?symbol=BTCUSDT',
    icon: Icons.candlestick_chart,
    run: _binance,
  ),
  ApiFeature(
    id: 'cryptocompare',
    name: 'CryptoCompare',
    category: kCatCrypto,
    description: 'BTC → USD / TRY / EUR anlık fiyat (aggregator kaynağı). Anahtar gerekmez.',
    endpoint:
        'https://min-api.cryptocompare.com/data/price?fsym=BTC&tsyms=USD,TRY,EUR',
    icon: Icons.trending_up,
    run: _cryptocompare,
  ),
  ApiFeature(
    id: 'frankfurter',
    name: 'Frankfurter Döviz',
    category: kCatCrypto,
    description: 'Avrupa Merkez Bankası referans kurları: 1 USD → TRY, EUR, GBP. Anahtar gerekmez.',
    endpoint: 'https://api.frankfurter.app/latest?from=USD&to=TRY,EUR,GBP',
    icon: Icons.euro,
    run: _frankfurter,
  ),
];

Future<String> _coingecko() => apiJsonPretty(
    'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana&vs_currencies=usd,try&include_24hr_change=true');

Future<String> _coinpaprika() =>
    apiJsonPretty('https://api.coinpaprika.com/v1/tickers/btc-bitcoin');

Future<String> _binance() =>
    apiJsonPretty('https://api.binance.com/api/v3/ticker/24hr?symbol=BTCUSDT');

Future<String> _cryptocompare() => apiJsonPretty(
    'https://min-api.cryptocompare.com/data/price?fsym=BTC&tsyms=USD,TRY,EUR');

Future<String> _frankfurter() =>
    apiJsonPretty('https://api.frankfurter.app/latest?from=USD&to=TRY,EUR,GBP');
