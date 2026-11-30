/// Ana menü: reklam afişi estetiği ile koşuya davet.
import 'dart:async';

import 'package:flutter/material.dart';

import 'ad_texts.dart';
import 'game_screen.dart';
import 'merge_screen.dart';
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
                top: size.height * 0.22,
                left: 0,
                right: 0,
                child: const Center(
                  child: Icon(Icons.wb_sunny, size: 120, color: Color(0xFFFFD54A)),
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
                        _chip(
                          Icons.monetization_on,
                          '${save.totalCoins}',
                          Colors.amber,
                        ),
                        _chip(
                          Icons.emoji_events,
                          'Rekor: ${save.highScore}',
                          Colors.lightBlueAccent,
                        ),
                      ],
                    ),
                    const Spacer(flex: 3),

                    // Logo
                    const Text(
                      'CRYBO',
                      style: TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: Colors.amber,
                        letterSpacing: -2,
                        shadows: [
                          Shadow(offset: Offset(3, 3), color: Colors.black54),
                          Shadow(blurRadius: 18, color: Colors.amberAccent),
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

                    // İkincil düğmeler
                    SizedBox(
                      width: size.width * 0.78,
                      child: OutlinedButton.icon(
                        onPressed: _openWorkshop,
                        icon: const Text('🃏', style: TextStyle(fontSize: 20)),
                        label: const Text(
                          'KART ATÖLYESİ — BİRLEŞTİR!',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amberAccent,
                          side: const BorderSide(color: Colors.amberAccent, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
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
    setState(() {}); // cüzdan/rekor güncellendi olabilir
  }

  Future<void> _openWorkshop() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MergeScreen(save: save)),
    );
    setState(() {});
  }

  void _showRules() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nasıl Oynanır?'),
        content: const Text(
          '• Ekrana dokun: zıpla (havada bir kez daha = çift zıplama)\n'
          '• Her 8 coin → bir tier büyürsün (en fazla 5)\n'
          '• Kırmızı mumlardan ve Korku Kuşlarından kaç\n'
          '• Coinler 10’luklara gelince kart düşer\n'
          '• Kart Atölyesi’nde aynı seviyeden 3 kartı birleştir: üst seviye\n'
          '• Reklamlara asla güvenme\n\n'
          'Kontrol: parmak = zıplama. Gerisi cesaret.',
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
