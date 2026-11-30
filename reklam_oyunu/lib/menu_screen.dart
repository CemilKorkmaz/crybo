/// Ana menü: reklam afişi estetiği ile koşuya davet.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'ad_texts.dart';
import 'game_screen.dart';
import 'save_data.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.save});

  final SaveData save;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _march;
  Timer? _adTimer;
  int _adIndex = 0;

  SaveData get save => widget.save;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      lowerBound: 0.94,
      upperBound: 1.06,
    )..repeat(reverse: true);
    _march = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _adTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() => _adIndex = (_adIndex + 1) % kMenuAds.length);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _adTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0533), Color(0xFF4A154B), Color(0xFFB34700)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Güneş
              Positioned(
                top: size.height * 0.16,
                left: 0,
                right: 0,
                child: const Center(
                  child: Icon(Icons.wb_sunny, size: 110, color: Color(0xFFFFD54A)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Üst sıra: cüzdan + rekor
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _chip(Icons.monetization_on, '${save.totalCoins}', Colors.amber),
                        _chip(Icons.straighten, 'Rekor: ${save.bestDistance} m',
                            Colors.lightBlueAccent),
                        _chip(Icons.groups, '${save.maxCrowd}', Colors.greenAccent),
                      ],
                    ),
                    const Spacer(flex: 3),

                    // Logo
                    const Text(
                      'CROWD',
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: Colors.lightBlueAccent,
                        letterSpacing: -1,
                        shadows: [
                          Shadow(offset: Offset(3, 3), color: Colors.black54),
                          Shadow(blurRadius: 18, color: Colors.lightBlueAccent),
                        ],
                      ),
                    ),
                    const Text(
                      'R U N',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 26,
                        shadows: [Shadow(offset: Offset(2, 2), color: Colors.black54)],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'REKLAM OYUNU',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Mavi orduyu büyüt, kapılardan geç',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const Spacer(flex: 2),

                    // OYNA düğmesi (nabız gibi atar)
                    ScaleTransition(
                      scale: _pulse,
                      child: SizedBox(
                        width: size.width * 0.78,
                        height: 78,
                        child: ElevatedButton(
                          onPressed: _play,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Colors.black, width: 4),
                            ),
                            elevation: 8,
                          ),
                          child: const Text(
                            '▶ OYNA!',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'bedava tabii ki (reklamlarla)',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const Spacer(flex: 2),

                    SizedBox(
                      width: size.width * 0.78,
                      child: TextButton(
                        onPressed: _showRules,
                        child: const Text(
                          'Nasıl oynanır?',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Yürüyen mavi kalabalık şeridi
              Positioned(
                bottom: 132,
                left: 0,
                right: 0,
                height: 66,
                child: AnimatedBuilder(
                  animation: _march,
                  builder: (_, __) =>
                      CustomPaint(painter: _MarchingCrowdPainter(_march.value)),
                ),
              ),

              // Dönen sahte reklam metni (en altta)
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: Text(
                    kMenuAds[_adIndex],
                    key: ValueKey(_adIndex),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Future<void> _play() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameScreen(save: save)),
    );
    setState(() {}); // cüzdan/rekor güncellendi
  }

  void _showRules() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nasıl Oynanır?'),
        content: const Text(
          '• Parmağınla sola/sağa sürüklen: kalabalığı yönlendir\n'
          '• Mavi kapılardan geç: +40 gibi bonus alırsın (kalabalığın büyür)\n'
          '• Altın kapı: kalabalığın x2 olur\n'
          '• Kırmızı kapı: kalabalığının bir kısmını kaybedersin\n'
          '• Dikenli bariyerler: kalabalığın ~%30\'u eksilir (boş tarafa kaç)\n'
          '• Coin topla, mesafe rekoru kır\n'
          '• Kalabalık sıfırlanırsa oyun biter\n\n'
          'Not: Bu oyun reklamların ta kendisidir. Reklamlara asla güvenme.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ANLADIM'),
          ),
        ],
      ),
    );
  }
}

/// Menüde alttan geçen yürüyen kalabalık (reklam hissi).
class _MarchingCrowdPainter extends CustomPainter {
  const _MarchingCrowdPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final groundY = h - 6;

    // Zemin gölgesi
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, 2),
      Paint()..color = Colors.black26,
    );

    const bodyColors = [Color(0xFF1E88E5), Color(0xFF2196F3), Color(0xFF1565C0)];
    const headColors = [Color(0xFF4FC3F7), Color(0xFF81D4FA), Color(0xFF29B6F6)];

    for (var i = 0; i < 11; i++) {
      final spacing = size.width / 9;
      final x = ((i * spacing + t * spacing * 1.6) % (size.width + 70)) - 35;
      final fs = 0.85 + (i % 3) * 0.16;
      final bounce = (sin(t * 6.283 * 3 + i * 1.4).abs()) * 4 * fs;
      final y = groundY - bounce;
      final legSwing = sin(t * 6.283 * 3.4 + i * 1.9) * 4.5 * fs;
      final shade = i % 3;

      final legPaint = Paint()..color = const Color(0xFF0D47A1);
      canvas.drawRect(Rect.fromLTWH(x - 3.6 * fs, y - 8 * fs + legSwing, 2.8 * fs, 8 * fs), legPaint);
      canvas.drawRect(Rect.fromLTWH(x + 0.8 * fs, y - 8 * fs - legSwing, 2.8 * fs, 8 * fs), legPaint);

      final bodyW = 9.4 * fs;
      final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - bodyW / 2, y - 19 * fs, bodyW, 14 * fs),
        Radius.circular(bodyW / 2),
      );
      canvas.drawRRect(body, Paint()..color = bodyColors[shade]);
      canvas.drawCircle(
        Offset(x, y - 21.5 * fs),
        5.0 * fs,
        Paint()..color = headColors[shade],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MarchingCrowdPainter oldDelegate) =>
      oldDelegate.t != t;
}
