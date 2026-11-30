/// CRYBO RUN — oyun ekranı: zıpla, coin topla, büyü, çakılma.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'ad_texts.dart';
import 'merge_screen.dart';
import 'save_data.dart';

class _Obstacle {
  double x;
  final double width;
  final double height;
  final bool flying;
  final double phase;
  _Obstacle({
    required this.x,
    required this.width,
    required this.height,
    this.flying = false,
    this.phase = 0,
  });
}

class _CoinEnt {
  double x;
  double y; // yerden yükseklik (px)
  _CoinEnt({required this.x, required this.y});
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.save});

  final SaveData save;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const double _playerX = 70;
  static const double _gravity = 2600;

  final _rng = Random();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  SaveData get save => widget.save;

  // --- oyun durumu ---
  double _t = 0;
  double _distance = 0;
  double _speed = 280;
  double _playerH = 0; // yerden yükseklik
  double _playerVy = 0;
  bool _doubleJumped = false;
  int _tier = 1;
  int _startTier = 1;
  int _coinCount = 0;
  int _coinValue = 0;
  double _obsTimer = 1.4;
  double _coinTimer = 0.6;
  double _toastTimer = 6.0;
  double _toastShow = 0;
  String _toast = '';
  bool _over = false;
  String _overTitle = '';
  bool _newRecord = false;
  List<String> _drops = [];
  double _viewW = 400;

  final List<_Obstacle> _obstacles = [];
  final List<_CoinEnt> _coinsList = [];

  int get _jumpLevel => save.effectiveLevel('jump');
  int get _magnetLevel => save.effectiveLevel('magnet');
  int get _valueLevel => save.effectiveLevel('value');
  int get _starterLevel => save.effectiveLevel('starter');

  double get _jumpV => 950 * (1 + 0.08 * _jumpLevel);
  double get _magnetR => 40 + 30.0 * _magnetLevel;
  int get _coinEach => 1 + _valueLevel;
  double get _playerScale => 1 + 0.32 * (_tier - 1);
  double get _playerW => 30 * _playerScale;
  double get _playerHeight => 74 * _playerScale;
  int get _score => (_distance * 0.6 + _coinValue * 10).floor();
  int get _coinsToNextTier => 8 - _coinCount % 8;

  @override
  void initState() {
    super.initState();
    _startTier = (1 + _starterLevel).clamp(1, 5);
    _tier = _startTier;
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _jump() {
    if (_over) return;
    if (_playerH <= 0) {
      _playerVy = _jumpV;
      _doubleJumped = false;
    } else if (!_doubleJumped) {
      _playerVy = _jumpV * 0.85;
      _doubleJumped = true;
    }
  }

  void _tick(Duration elapsed) {
    if (_over) return;
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    if (dt > 0.05) dt = 0.05; // takılmalarda sıçrama olmasın

    var hit = false;
    setState(() {
      _t += dt;
      _distance += _speed * dt;
      _speed = min(700, 280 + _distance * 0.045);

      // fizik
      _playerVy -= _gravity * dt;
      _playerH += _playerVy * dt;
      if (_playerH <= 0) {
        _playerH = 0;
        _playerVy = 0;
        _doubleJumped = false;
      }

      // engeller
      _obsTimer -= dt;
      if (_obsTimer <= 0) {
        final interval =
            (1.15 + _rng.nextDouble() * 0.9) * (280 / _speed);
        _obsTimer = interval.clamp(0.55, 1.6);
        final flying = _rng.nextDouble() < 0.3;
        if (flying) {
          _obstacles.add(_Obstacle(
            x: _viewW + 80,
            width: 48,
            height: 32,
            flying: true,
            phase: _rng.nextDouble() * 6.28,
          ));
        } else {
          _obstacles.add(_Obstacle(
            x: _viewW + 80,
            width: 30 + _rng.nextDouble() * 18,
            height: 50 + _rng.nextDouble() * 100,
          ));
        }
      }

      // coin yayları
      _coinTimer -= dt;
      if (_coinTimer <= 0) {
        _coinTimer = 1.15 + _rng.nextDouble() * 0.85;
        final startX = _viewW + 70;
        for (var i = 0; i < 5; i++) {
          final arc = sin((i / 4) * pi) * 120;
          _coinsList.add(_CoinEnt(x: startX + i * 46, y: 60 + arc));
        }
      }

      // hareket ve temizlik
      final dx = _speed * dt;
      for (final o in _obstacles) {
        o.x -= dx;
      }
      for (final c in _coinsList) {
        c.x -= dx;
      }

      // mıknatıs + coin toplama
      final cx = _playerX + _playerW / 2;
      final cy = _playerH + _playerHeight / 2;
      final collected = <_CoinEnt>[];
      for (final c in _coinsList) {
        final ddx = c.x - cx;
        final ddy = c.y - cy;
        final d = sqrt(ddx * ddx + ddy * ddy);
        if (d < _magnetR && d > 1) {
          c.x -= ddx * dt * 5;
          c.y -= ddy * dt * 5;
        }
        if (ddx.abs() < _playerW / 2 + 18 && ddy.abs() < _playerHeight / 2 + 18) {
          collected.add(c);
        }
      }
      if (collected.isNotEmpty) {
        _coinsList.removeWhere(collected.contains);
        _coinCount += collected.length;
        _coinValue += collected.length * _coinEach;
        final newTier = (_startTier + _coinCount ~/ 8).clamp(1, 5);
        if (newTier != _tier) {
          _tier = newTier;
          _toast = 'TIER $_tier!';
          _toastShow = 1.6;
        }
      }

      // çakılma kontrolü
      final pLeft = _playerX;
      final pRight = _playerX + _playerW;
      final pBottom = _playerH;
      final pTop = _playerH + _playerHeight;
      for (final o in _obstacles) {
        final oLeft = o.x;
        final oRight = o.x + o.width;
        if (oRight < pLeft || oLeft > pRight) continue;
        double oBottom, oTop;
        if (o.flying) {
          final alt = 130 + sin(_t * 3.5 + o.phase) * 40;
          oBottom = alt;
          oTop = alt + 32;
        } else {
          oBottom = 0;
          oTop = o.height;
        }
        if (oTop > pBottom && oBottom < pTop) {
          hit = true;
          return; // setState bloğundan çık, oyun sonu dışarıda halledilir
        }
      }

      _obstacles.removeWhere((o) => o.x < -160);
      _coinsList.removeWhere((c) => c.x < -60);

      // reklam parodisi toast'ları
      _toastTimer -= dt;
      if (_toastTimer <= 0) {
        _toast = kRunToasts[_rng.nextInt(kRunToasts.length)];
        _toastShow = 2.4;
        _toastTimer = 11 + _rng.nextDouble() * 4;
      }
      if (_toastShow > 0) _toastShow -= dt;
    });
    if (hit) _gameOver();
  }

  void _gameOver() {
    if (_over) return;
    final score = _score;
    _newRecord = score > widget.save.highScore;
    setState(() {
      _over = true;
      _overTitle = kGameOverTitles[_rng.nextInt(kGameOverTitles.length)];
    });
    _ticker.stop();
    widget.save
        .bankRun(
          coinsValue: _coinValue,
          coinsCount: _coinCount,
          score: score,
          tier: _tier,
        )
        .then((drops) {
      if (!mounted) return;
      setState(() => _drops = drops);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _viewW = size.width;
          return GestureDetector(
            onTapDown: (_) => _jump(),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                CustomPaint(
                  size: size,
                  painter: _GamePainter(state: this, size: size),
                ),
                // HUD
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'SKOR',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                letterSpacing: 3,
                              ),
                            ),
                            Text(
                              '$_score',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                height: 1,
                                shadows: [
                                  Shadow(offset: Offset(2, 2), color: Colors.black54),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.monetization_on,
                                    color: Colors.amber, size: 20),
                                const SizedBox(width: 4),
                                Text(
                                  '$_coinValue',
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'TIER $_tier  •  sonraki: $_coinsToNextTier coin',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white54),
                              onPressed: _gameOver,
                              tooltip: 'Turu bitir (ödüller bankaya)',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Reklam parodisi toast
                if (_toastShow > 0)
                  Positioned(
                    top: 110,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: Text(
                          _toast,
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Sahte reklam banner'ı (hep orada)
                Positioned(
                  bottom: 2,
                  left: 0,
                  right: 0,
                  child: const Text(
                    'REKLAM • Crybo Bot: gerçek hayatta da kazandırır — Crybo’yu indir! (buraya tıklama, oyun dışında zaten)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white24, fontSize: 9),
                  ),
                ),
                if (_over) _buildGameOverOverlay(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    // Düşen kartları isim bazında say
    final counts = <String, int>{};
    for (final d in _drops) {
      counts[d] = (counts[d] ?? 0) + 1;
    }
    final dropEntries = counts.entries.toList();

    return Positioned.fill(
      child: Container(
        color: Colors.black87,
        padding: const EdgeInsets.all(22),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _overTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SKOR: $_score',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.w900,
                    fontSize: 38,
                  ),
                ),
                if (_newRecord)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      '🏆 YENİ REKOR!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                _statRow('Toplanan coin', '$_coinValue'),
                _statRow('En yüksek tier', 'T$_tier'),
                _statRow('Kat edilen mesafe', '${_distance.floor()} px'),
                const SizedBox(height: 16),
                if (dropEntries.isNotEmpty) ...[
                  const Text(
                    'DÜŞEN KARTLAR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.lightBlueAccent,
                      letterSpacing: 2,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final e in dropEntries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${_cardTitle(e.key)}  ×${e.value}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                ] else
                  const Text(
                    'Kart düşmedi (her 10 coin = 1 kart)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => GameScreen(save: widget.save),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'TEKRAR OYNA!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MergeScreen(save: widget.save),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.amberAccent,
                    side: const BorderSide(color: Colors.amberAccent),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('KART ATÖLYESİ’NE GİT'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Menü',
                      style: TextStyle(color: Colors.white60)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _cardTitle(String drop) {
    final parts = drop.split(':');
    final type = parts[0];
    final level = parts.length > 1 ? parts[1] : '1';
    return '${kCardNames[type] ?? type} Lv$level';
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tüm sahneyi çizen ressam.
class _GamePainter extends CustomPainter {
  _GamePainter({required this.state, required this.size});

  final _GameScreenState state;
  final Size size;

  static const double groundRatio = 0.78;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = canvasSize.width;
    final h = canvasSize.height;
    final groundY = h * groundRatio;

    // Gökyüzü
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1A0533), Color(0xFF4A154B), Color(0xFFB34700)],
      ).createShader(Rect.fromLTWH(0, 0, w, groundY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, groundY), sky);

    // Yıldızlar (sabit sahte gökyüzü)
    final starPaint = Paint()..color = Colors.white24;
    for (var i = 0; i < 40; i++) {
      final sx = ((i * 97.3) % w);
      final sy = ((i * 53.7) % (groundY * 0.45));
      canvas.drawCircle(Offset(sx, sy), (i % 3) * 0.5 + 0.6, starPaint);
    }

    // Güneş
    final sunY = groundY - 40 - 60 * sin(state._t * 0.2);
    canvas.drawCircle(
      Offset(w * 0.78, sunY),
      52,
      Paint()
        ..color = const Color(0xFFFFD54A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );
    canvas.drawCircle(
      Offset(w * 0.78, sunY),
      38,
      Paint()..color = const Color(0xFFFFE082),
    );

    // Uzak bina silsilesi (paralaks)
    final skylinePaint = Paint()..color = const Color(0xFF2A0939);
    const buildingW = 130.0;
    const count = 26;
    final shift = (state._distance * 0.35) % (buildingW * count);
    for (var i = -1; i < count + 1; i++) {
      final raw = i * buildingW - shift;
      final bh = 50 + (((i + 100) * 2654435761) % 1000) / 1000 * 170;
      canvas.drawRect(
        Rect.fromLTWH(raw, groundY - bh, buildingW - 18, bh),
        skylinePaint,
      );
    }

    // Zemin
    final groundPaint = Paint()..color = const Color(0xFF1B1030);
    canvas.drawRect(Rect.fromLTWH(0, groundY, w, h - groundY), groundPaint);
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, w, 4),
      Paint()..color = const Color(0xFFFF6D00),
    );
    // Şerit çizgileri (hareket eder)
    final dashPaint = Paint()..color = Colors.white12;
    final dashShift = state._distance % 90;
    for (var x = -dashShift; x < w; x += 90) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, groundY + (h - groundY) / 2 - 3, 44, 6),
          const Radius.circular(3),
        ),
        dashPaint,
      );
    }

    // Coinler
    for (final c in state._coinsList) {
      final cy = groundY - c.y;
      canvas.drawCircle(
        Offset(c.x, cy),
        12,
        Paint()..color = const Color(0xFFFFC107),
      );
      canvas.drawCircle(
        Offset(c.x, cy),
        12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFF7A4E00),
      );
      canvas.drawCircle(
        Offset(c.x - 3, cy - 3),
        3.5,
        Paint()..color = const Color(0xFFFFF59D),
      );
      _paintText(canvas, 'C', Offset(c.x - 5.5, cy - 8), 13,
          const Color(0xFF5D3A00), FontWeight.w900);
    }

    // Engeller
    for (final o in state._obstacles) {
      if (o.flying) {
        final alt = 130 + sin(state._t * 3.5 + o.phase) * 40;
        _paintBird(canvas, o.x, groundY - alt - 16, state._t, o.phase);
      } else {
        _paintCandle(canvas, o.x, groundY, o.width, o.height);
      }
    }

    // Oyuncu (uzun ve yeşil, elbette)
    _paintPlayer(canvas, groundY);
  }

  void _paintCandle(Canvas canvas, double x, double groundY, double w,
      double height) {
    final bodyTop = groundY - height;
    // Mum fitili
    canvas.drawRect(
      Rect.fromLTWH(x + w / 2 - 3, bodyTop - 18, 6, 22),
      Paint()..color = const Color(0xFFB71C1C),
    );
    // Gövde
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, bodyTop, w, height),
      const Radius.circular(5),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFEF5350));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF8E0000),
    );
    // Düşüş oku
    final arrowPaint = Paint()..color = Colors.white;
    final cx = x + w / 2;
    final arrowY = bodyTop + height * 0.35;
    final path = Path()
      ..moveTo(cx - 9, arrowY)
      ..lineTo(cx + 9, arrowY)
      ..lineTo(cx, arrowY + 16)
      ..close();
    canvas.drawPath(path, arrowPaint);
  }

  void _paintBird(
      Canvas canvas, double x, double centerY, double t, double phase) {
    final flap = sin(t * 9 + phase) * 10;
    final body = Paint()..color = const Color(0xFF90A4AE);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x + 24, centerY), width: 44, height: 26),
      body,
    );
    // Kanat
    final wing = Path()
      ..moveTo(x + 24, centerY)
      ..lineTo(x + 6, centerY - 14 - flap)
      ..lineTo(x + 40, centerY - 8 - flap)
      ..close();
    canvas.drawPath(wing, Paint()..color = const Color(0xFF607D8B));
    // Göz (kızgın)
    canvas.drawCircle(
        Offset(x + 38, centerY - 3), 3.2, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(x + 39.2, centerY - 3), 1.5, Paint()..color = Colors.red);
    // Gaga
    final beak = Path()
      ..moveTo(x + 46, centerY)
      ..lineTo(x + 56, centerY + 3)
      ..lineTo(x + 46, centerY + 6)
      ..close();
    canvas.drawPath(beak, Paint()..color = Colors.orange);
  }

  void _paintPlayer(Canvas canvas, double groundY) {
    final s = state._playerScale;
    final pw = state._playerW;
    final ph = state._playerHeight;
    final px = _GameScreenState._playerX;
    final py = groundY - state._playerH - ph; // üst y

    // Bacaklar
    final legSwing =
        state._playerH <= 0 ? sin(state._t * (state._speed / 22)) * 8 : 0.0;
    final legPaint = Paint()..color = const Color(0xFF00695C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(px + pw * 0.22, groundY - state._playerH - 14 + legSwing, 9 * s, 16),
        const Radius.circular(4),
      ),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(px + pw * 0.62, groundY - state._playerH - 14 - legSwing, 9 * s, 16),
        const Radius.circular(4),
      ),
      legPaint,
    );

    // Gövde (uzun hap)
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(px, py, pw, ph),
      Radius.circular(pw / 2),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF26C6DA));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF00838F),
    );

    // Gözler
    final eyeY = py + ph * 0.22;
    canvas.drawCircle(
        Offset(px + pw * 0.62, eyeY), 5.5 * s, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(px + pw * 0.68, eyeY), 2.6 * s, Paint()..color = Colors.black);

    // Tier yıldızları
    for (var i = 0; i < state._tier; i++) {
      _paintText(
        canvas,
        '★',
        Offset(px + 2 + i * 16.0, py - 22),
        13,
        const Color(0xFFFFD54A),
        FontWeight.bold,
      );
    }
  }

  void _paintText(Canvas canvas, String text, Offset topLeft, double fontSize,
      Color color, FontWeight weight) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, topLeft);
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) => true;
}
