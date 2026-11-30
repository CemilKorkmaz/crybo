/// Kayıt sistemi: cüzdan, rekor, en yüksek tier, kart envanteri.
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

const Map<String, String> kCardNames = {
  'jump': 'Zıplama Yayı',
  'magnet': 'Mıknatıs',
  'value': 'Coin Değeri',
  'starter': 'Başlangıç Boyutu',
};

const Map<String, String> kCardEffects = {
  'jump': 'Zıplama gücü +%8 / seviye',
  'magnet': 'Çekim yarıçapı +30 / seviye',
  'value': 'Her coin +1 değer / seviye',
  'starter': 'Başlangıç tieri +1 / seviye',
};

class SaveData {
  int totalCoins;
  int highScore;
  int bestTier;
  int gamesPlayed;

  /// Kart envanteri: tür -> sahip olunan seviyelerin listesi. Örn. {'jump': [1,1,2]}
  final Map<String, List<int>> inventory;

  SaveData({
    this.totalCoins = 0,
    this.highScore = 0,
    this.bestTier = 1,
    this.gamesPlayed = 0,
    Map<String, List<int>>? inventory,
  }) : inventory = inventory ?? {'jump': [1, 1, 1]};

  static Future<SaveData> load() async {
    final p = await SharedPreferences.getInstance();
    Map<String, List<int>> inv;
    final raw = p.getString('inventory');
    if (raw == null) {
      // Hediye: ilk birleştirmeni hemen yapabilirsin
      inv = {'jump': [1, 1, 1]};
    } else {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        inv = decoded.map((k, v) => MapEntry(k, List<int>.from(v as List)));
      } catch (_) {
        inv = {'jump': [1, 1, 1]};
      }
    }
    return SaveData(
      totalCoins: p.getInt('coins') ?? 0,
      highScore: p.getInt('highScore') ?? 0,
      bestTier: p.getInt('bestTier') ?? 1,
      gamesPlayed: p.getInt('gamesPlayed') ?? 0,
      inventory: inv,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('coins', totalCoins);
    await p.setInt('highScore', highScore);
    await p.setInt('bestTier', bestTier);
    await p.setInt('gamesPlayed', gamesPlayed);
    await p.setString('inventory', jsonEncode(inventory));
  }

  int countOf(String type, int level) =>
      (inventory[type] ?? const []).where((l) => l == level).length;

  int effectiveLevel(String type) {
    final list = inventory[type] ?? const [];
    if (list.isEmpty) return 0;
    final maxLevel = list.reduce((a, b) => a > b ? a : b);
    return maxLevel.clamp(0, 5);
  }

  int totalCards() =>
      inventory.values.fold(0, (sum, list) => sum + list.length);

  bool canMerge(String type, int level) =>
      level < 5 && countOf(type, level) >= 3;

  Future<void> merge(String type, int level) async {
    final list = inventory[type];
    if (list == null) return;
    var removed = 0;
    for (var i = list.length - 1; i >= 0 && removed < 3; i--) {
      if (list[i] == level) {
        list.removeAt(i);
        removed++;
      }
    }
    list.add(level + 1);
    await save();
  }

  int mergeablePairs() {
    var total = 0;
    for (final entry in inventory.entries) {
      for (var level = 1; level < 5; level++) {
        total += countOf(entry.key, level) ~/ 3;
      }
    }
    return total;
  }

  int adPower() {
    return ['jump', 'magnet', 'value', 'starter']
        .fold(0, (sum, t) => sum + effectiveLevel(t) * 100);
  }

  /// Oyun bittiğinde cüzdanı ve ödülleri hesaplar; düşüş kartlarını döndürür.
  Future<List<String>> bankRun({
    required int coinsValue,
    required int coinsCount,
    required int score,
    required int tier,
  }) async {
    totalCoins += coinsValue;
    gamesPlayed += 1;
    if (score > highScore) highScore = score;
    if (tier > bestTier) bestTier = tier;

    final drops = <String>[];
    final pulls = coinsCount ~/ 10;
    for (var i = 0; i < pulls; i++) {
      drops.add(_rollCard());
    }
    for (final d in drops) {
      final parts = d.split(':');
      inventory.putIfAbsent(parts[0], () => []).add(int.parse(parts[1]));
    }
    await save();
    return drops;
  }

  static final _rng = Random();

  static String _rollCard() {
    const types = ['jump', 'magnet', 'value', 'starter'];
    final type = types[_rng.nextInt(types.length)];
    final roll = _rng.nextDouble();
    final level = roll < 0.75 ? 1 : (roll < 0.93 ? 2 : 3);
    return '$type:$level';
  }
}
