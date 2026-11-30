/// Kayıt: cüzdan, en iyi mesafe, en büyük kalabalık, oyun sayısı.
import 'package:shared_preferences/shared_preferences.dart';

class SaveData {
  int totalCoins;
  int bestDistance;
  int maxCrowd;
  int gamesPlayed;

  SaveData({
    this.totalCoins = 0,
    this.bestDistance = 0,
    this.maxCrowd = 0,
    this.gamesPlayed = 0,
  });

  static Future<SaveData> load() async {
    final p = await SharedPreferences.getInstance();
    return SaveData(
      totalCoins: p.getInt('coins') ?? 0,
      bestDistance: p.getInt('best_distance') ?? 0,
      maxCrowd: p.getInt('max_crowd') ?? 0,
      gamesPlayed: p.getInt('games_played') ?? 0,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('coins', totalCoins);
    await p.setInt('best_distance', bestDistance);
    await p.setInt('max_crowd', maxCrowd);
    await p.setInt('games_played', gamesPlayed);
  }

  /// Oyun bitince ödülleri işler.
  Future<void> bankRun({
    required int coins,
    required int distance,
    required int peakCrowd,
  }) async {
    totalCoins += coins;
    gamesPlayed += 1;
    if (distance > bestDistance) bestDistance = distance;
    if (peakCrowd > maxCrowd) maxCrowd = peakCrowd;
    await save();
  }
}
