/// Kart Atölyesi: aynı seviyeden 3 kartı birleştirip üst seviye al.
import 'package:flutter/material.dart';

import 'save_data.dart';

const Map<String, IconData> kCardIconsMap = {
  'jump': Icons.keyboard_double_arrow_up,
  'magnet': Icons.attractions,
  'value': Icons.monetization_on,
  'starter': Icons.baby_changing_station,
};

const Map<String, Color> kCardColors = {
  'jump': Colors.greenAccent,
  'magnet': Colors.redAccent,
  'value': Colors.amber,
  'starter': Colors.lightBlueAccent,
};

class MergeScreen extends StatefulWidget {
  const MergeScreen({super.key, required this.save});

  final SaveData save;

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen> {
  static const _types = ['jump', 'magnet', 'value', 'starter'];

  SaveData get save => widget.save;

  @override
  Widget build(BuildContext context) {
    final merges = save.mergeablePairs();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KART ATÖLYESİ'),
        backgroundColor: Colors.black54,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF141E30), Color(0xFF243B53)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Özet kartı
            Card(
              color: const Color(0xFF1F2A40),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat('🪙 Cüzdan', '${save.totalCoins}', Colors.amber),
                    _stat('💪 Güç', '${save.adPower()}', Colors.greenAccent),
                    _stat('✨ Birleştirme', '$merges', Colors.lightBlueAccent),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                'Aynı türden ve seviyeden 3 kartı birleştir → 1 üst seviye kart. '
                'Her kart türü kalıcı bonus verir.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            for (final type in _types) _buildTrack(type),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Kartlar nasıl kazanılır: koşuda her 10 coin\'de 1 kart düşer. '
                'Coin değeri yükselirse daha çok değer ama kart için Coin SAYISI önemli.',
                style: TextStyle(color: Colors.white38, fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildTrack(String type) {
    final eff = save.effectiveLevel(type);
    final name = kCardNames[type] ?? type;
    final effect = kCardEffects[type] ?? '';
    final color = kCardColors[type] ?? Colors.white;
    final icon = kCardIconsMap[type] ?? Icons.star;
    final counts = <int, int>{};
    for (final level in save.inventory[type] ?? const <int>[]) {
      counts[level] = (counts[level] ?? 0) + 1;
    }
    final levels = counts.keys.toList()..sort();

    return Card(
      color: const Color(0xFF1F2A40),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(effect,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
                Column(
                  children: [
                    const Text('Seviye',
                        style: TextStyle(color: Colors.white54, fontSize: 10)),
                    Text(
                      '$eff',
                      style: TextStyle(
                        color: color,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Seviye satırı: her seviye için kaç kart + birleştir düğmesi
            for (final level in levels)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withOpacity(0.5)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Lv$level',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('× ${counts[level]}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 16)),
                    const Spacer(),
                    if (save.canMerge(type, level))
                      SizedBox(
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () async {
                            await save.merge(type, level);
                            setState(() {});
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$name Lv$level ×3 → Lv${level + 1}! ✨',
                                  ),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: color,
                            foregroundColor: Colors.black,
                          ),
                          child: Text('Birleştir → Lv${level + 1}'),
                        ),
                      ),
                  ],
                ),
              ),
            if (levels.isEmpty)
              const Text('Bu karttan hiç yok — koş ve coin topla!',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
