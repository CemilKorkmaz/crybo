/// CROWD RUN — perspektifli mavi kalabalık koşusu.
/// Kapılardan geç, kalabalığı büyüt, dikenlerden kaç.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'ad_texts.dart';
import 'save_data.dart';

enum _GateKind { add, sub, mul }

class _GateEnt {
  double z; // metre cinsinden ileride
  bool done = false; // z=0'dan bir kez geçti mi
  final _GateKind leftKind, rightKind;
  final double leftValue, rightValue;
  final String leftLabel, rightLabel;
  _GateEnt({
    required this.z,
    required this.leftKind,
    required this.leftValue,
    required this.leftLabel,
    required this.rightKind,
    required this.rightValue,
    required this.rightLabel,
  });
}

class _WallEnt {
  double z;
  bool done = false;
  final double laneA, laneB; // kapladığı şerit aralığı
  _WallEnt({required this.z, required this.laneA, required this.laneB});
}

class _CoinEnt {
  double z;
  double lane;
  _CoinEnt({required this.z, required this.lane});
}

class _Popup {
  final String text;
  final Color color;
  final double lane;
  double age = 0;
  _Popup({required this.text, required this.color, required this.lane});
}

class _Particle {
  double x, y, vx, vy;
  final Color color;
  final double size;
  double age = 0;
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
  });
}

class _IslandEnt {
  double z;
  final bool left;
  _IslandEnt({required this.z, required this.left});
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.save});

  final SaveData save;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const double viewDist = 120.0; // görüş mesafesi (metre)

  final _rng = Random();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  SaveData get save => widget.save;

  // --- dünya durumu ---
  double _t = 0;
  double _distance = 0;
  double _speed = 8;
  double _lane = 0; // -1 .. 1
  int _crowd = 12;
  int _peakCrowd = 12;
  int _coins = 0;
  double _nextGate = 22;
  double _nextWall = 40;
  double _nextCoin = 10;
  double _toastTimer = 6;
  double _toastShow = 0;
  String _toast = '';
  double _shake = 0;
  double _flash = 0;
  double _bounce = 0;
  bool _over = false;
  String _overTitle = '';
  bool _newRecord = false;
  int _finalDistance = 0;
  double _viewW = 400;
  double _viewH = 800;
  double _nextIsland = 60;

  final List<_GateEnt> _gates = [];
  final List<_WallEnt> _walls = [];
  final List<_CoinEnt> _coinList = [];
  final List<_Popup> _popups = [];
  final List<_Particle> _particles = [];
  final List<_IslandEnt> _islands = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  int get _score => _distance.floor() + _coins * 5;

  void _onDragUpdate(DragUpdateDetails d, double width) {
    if (_over) return;
    setState(() {
      _lane = (_lane + d.delta.dx / (width * 0.42)).clamp(-0.92, 0.92);
    });
  }

  void _tick(Duration elapsed) {
    if (_over) return;
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    if (dt > 0.05) dt = 0.05;

    var died = false;
    setState(() {
      _t += dt;
      _speed = min(15.5, 8.0 + _distance * 0.008);
      final dz = _speed * dt;
      _distance += dz;

      // üretim planlaması (mesafe bazlı)
      if (_distance >= _nextGate) {
        _spawnGate();
        _nextGate = _distance + 55 + _rng.nextDouble() * 35;
      }
      if (_distance >= _nextWall) {
        _spawnWall();
        _nextWall = _distance + 40 + _rng.nextDouble() * 26;
      }
      if (_distance >= _nextCoin) {
        _spawnCoinArc();
        _nextCoin = _distance + 20 + _rng.nextDouble() * 12;
      }
      if (_distance >= _nextIsland) {
        _islands.add(_IslandEnt(z: viewDist, left: _rng.nextBool()));
        _nextIsland = _distance + 180 + _rng.nextDouble() * 140;
      }

      // ilerlet
      for (final g in _gates) {
        g.z -= dz;
      }
      for (final w in _walls) {
        w.z -= dz;
      }
      for (final c in _coinList) {
        c.z -= dz;
      }
      for (final i in _islands) {
        i.z -= dz * 0.92; // paralaks hissi
      }
      _islands.removeWhere((i) => i.z < -4);

      // kapılar: z=0'ı geçince uygula (bir kez)
      for (final g in _gates) {
        if (!g.done && g.z <= 0) {
          g.done = true;
          final left = _lane < 0;
          final kind = left ? g.leftKind : g.rightKind;
          final value = left ? g.leftValue : g.rightValue;
          final label = left ? g.leftLabel : g.rightLabel;
          _applyGate(kind, value, label, left ? -0.5 : 0.5);
        }
      }
      if (_crowd <= 0) died = true;
      _gates.removeWhere((g) => g.z < -3);

      // dikenler: z=0'ı geçince şerit çakışması varsa kes (bir kez)
      for (final w in _walls) {
        if (!w.done && w.z <= 0) {
          w.done = true;
          final playerHalf = 0.16; // kalabalığın yarı genişliği (şerit)
          final overlap = _lane + playerHalf > w.laneA && _lane - playerHalf < w.laneB;
          if (overlap) {
            final kill = min(_crowd, max(4, (_crowd * 0.3).ceil()));
            _crowd -= kill;
            _flash = 0.7;
            _shake = 0.65;
            _popups.add(_Popup(text: '-$kill', color: const Color(0xFFFF5252), lane: _lane));
            _burst(16, const Color(0xFFFF5252));
            SystemSound.play(SystemSoundType.click);
            if (_crowd <= 0) {
              _crowd = 0;
              died = true;
            }
          }
        }
      }
      _walls.removeWhere((w) => w.z < -3);

      // coinler
      for (final c in _coinList) {
        if ((c.z).abs() < 2.6 && (c.lane - _lane).abs() < 0.2) {
          c.z = -999; // toplandı işareti
          _coins++;
        }
      }
      _coinList.removeWhere((c) => c.z == -999 || c.z < -3);

      // tepe kalabalık + zamanlayıcılar
      if (_crowd > _peakCrowd) _peakCrowd = _crowd;
      _toastTimer -= dt;
      if (_toastTimer <= 0) {
        _toast = kRunToasts[_rng.nextInt(kRunToasts.length)];
        _toastShow = 2.2;
        _toastTimer = 12 + _rng.nextDouble() * 5;
      }
      if (_toastShow > 0) _toastShow -= dt;
      if (_shake > 0) _shake -= dt * 1.4;
      if (_flash > 0) _flash -= dt * 1.7;
      if (_bounce > 0) _bounce -= dt * 2.4;
      for (final p in _particles) {
        p.vy += 1500 * dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.age += dt;
      }
      _particles.removeWhere((p) => p.age > 1.0 || p.y > _viewH + 40);
      for (final p in _popups) {
        p.age += dt;
      }
      _popups.removeWhere((p) => p.age > 1.3);
    });
    if (died) _gameOver();
  }

  void _burst(int count, Color color) {
    final baseX = _viewW / 2 + _lane * (_viewW * 0.31);
    final baseY = _viewH * 0.84;
    for (var i = 0; i < count; i++) {
      final angle = -pi / 2 + (_rng.nextDouble() - 0.5) * 2.4;
      final speed = 180 + _rng.nextDouble() * 340;
      _particles.add(_Particle(
        x: baseX + (_rng.nextDouble() - 0.5) * 60,
        y: baseY - _rng.nextDouble() * 40,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        color: color,
        size: 3 + _rng.nextDouble() * 4.5,
      ));
    }
  }

  void _applyGate(_GateKind kind, double value, String label, double lane) {
    switch (kind) {
      case _GateKind.add:
        _crowd = min(400, _crowd + value.round());
        break;
      case _GateKind.mul:
        _crowd = min(400, (_crowd * value).round());
        break;
      case _GateKind.sub:
        _crowd = max(0, _crowd - (_crowd * value / 100).ceil());
        break;
    }
    _bounce = 0.4;
    final color = kind == _GateKind.sub
        ? const Color(0xFFFF5252)
        : const Color(0xFFFFFFFF);
    _popups.add(_Popup(text: label, color: color, lane: lane));
    _burst(kind == _GateKind.sub ? 14 : 12,
        kind == _GateKind.sub ? const Color(0xFFFF5252) : const Color(0xFFFFD54A));
    SystemSound.play(SystemSoundType.click);
    if (_crowd < 0) _crowd = 0; // ölüm kontrolü dışarıda (died bayrağı)
  }

  void _spawnGate() {
    var l = _rollGateSide();
    var r = _rollGateSide();
    // En az bir taraf pozitif olsun
    if (l.$1 == _GateKind.sub && r.$1 == _GateKind.sub) {
      final v = 20 + _rng.nextInt(25); // +20..+44
      l = (_GateKind.add, v.toDouble(), '+$v');
    }
    _gates.add(_GateEnt(
      z: viewDist,
      leftKind: l.$1,
      leftValue: l.$2,
      leftLabel: l.$3,
      rightKind: r.$1,
      rightValue: r.$2,
      rightLabel: r.$3,
    ));
  }

  // (tür, değer, etiket)
  (_GateKind, double, String) _rollGateSide() {
    final roll = _rng.nextDouble();
    if (roll < 0.09) {
      return (_GateKind.mul, 2, 'x2');
    } else if (roll < 0.22) {
      final pct = 25 + _rng.nextInt(20); // -25%..-45%
      return (_GateKind.sub, pct.toDouble(), '-$pct%');
    } else {
      final v = 20 + _rng.nextInt(45); // +20..+64
      return (_GateKind.add, v.toDouble(), '+$v');
    }
  }

  void _spawnWall() {
    final gapLeft = _rng.nextBool();
    final cut = gapLeft
        ? -0.15 + _rng.nextDouble() * 0.3 // sol boş, sağ dolu
        : -0.15 - _rng.nextDouble() * 0.3; // sağ boş, sol dolu
    if (gapLeft) {
      _walls.add(_WallEnt(z: viewDist, laneA: cut + 0.35, laneB: 1.05));
    } else {
      _walls.add(_WallEnt(z: viewDist, laneA: -1.05, laneB: cut - 0.35));
    }
  }

  void _spawnCoinArc() {
    final baseLane = (_rng.nextDouble() * 1.4) - 0.7;
    for (var i = 0; i < 8; i++) {
      final t = i / 7;
      final arc = sin(t * pi) * 0.35;
      _coinList.add(_CoinEnt(
        z: viewDist + i * 4.0,
        lane: (baseLane + sin(t * pi * 2) * 0.25 + arc * 0.1).clamp(-0.95, 0.95),
      ));
    }
  }

  void _gameOver() {
    if (_over) return;
    final distance = _distance.floor();
    _finalDistance = distance;
    _newRecord = distance > save.bestDistance;
    setState(() {
      _over = true;
      _overTitle = kGameOverTitles[_rng.nextInt(kGameOverTitles.length)];
    });
    _ticker.stop();
    save.bankRun(coins: _coins, distance: distance, peakCrowd: _peakCrowd);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.biggest;
          _viewW = s.width;
          _viewH = s.height;
          return GestureDetector(
            onHorizontalDragUpdate: (d) => _onDragUpdate(d, s.width),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                CustomPaint(
                  size: s,
                  painter: _GamePainter(state: this, size: s),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Mesafe / skor
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_distance.floor()} m',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                height: 1,
                                shadows: [
                                  Shadow(offset: Offset(2, 2), color: Colors.black45),
                                ],
                              ),
                            ),
                            Text(
                              'SKOR $_score',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            // Kalabalık sayacı
                            _hudPill(
                              Icons.groups,
                              '$_crowd',
                              Colors.lightBlueAccent,
                            ),
                            const SizedBox(width: 8),
                            _hudPill(
                              Icons.monetization_on,
                              '$_coins',
                              Colors.amber,
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white54),
                              onPressed: _gameOver,
                              tooltip: 'Turu bitir',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_toastShow > 0)
                  Positioned(
                    top: 96,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  bottom: 3,
                  left: 0,
                  right: 0,
                  child: Text(
                    'REKLAM • Crybo Bot: gerçek hayatta da kazandırır — Crybo’yu indir! (buraya tıklama, zaten bir şey olmuyor)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black26, fontSize: 9),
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

  Widget _hudPill(IconData icon, String text, Color color) {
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
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildGameOverOverlay() {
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
                  '$_finalDistance m',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.w900,
                    fontSize: 44,
                  ),
                ),
                if (_newRecord)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      '🏆 YENİ MESAFE REKORU!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                _statRow('Toplanan coin', '$_coins'),
                _statRow('En büyük kalabalık', '$_peakCrowd'),
                _statRow('Skor', '$_score'),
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
                    'TEKRAR KOŞ!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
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

/// Perspektif sahne ressamı.
class _GamePainter extends CustomPainter {
  _GamePainter({required this.state, required this.size});

  final _GameScreenState state;
  final Size size;

  static const double horizonRatio = 0.30;

  double get horizonY => size.height * horizonRatio;

  // z (metre uzaklık) -> ekran konumu + ölçek
  double _eased(double z) {
    final p = (1 - z / _GameScreenState.viewDist).clamp(0.0, 1.0);
    return pow(p, 1.75).toDouble();
  }

  double _yFor(double z) => horizonY + (size.height - horizonY) * _eased(z);

  double _halfWFor(double z) => 26 + (size.width * 0.72 - 26) * _eased(z);

  double _scaleFor(double z) => 0.10 + 1.05 * _eased(z);

  double _xFor(double z, double lane) =>
      size.width / 2 + lane * (_halfWFor(z) - 6);

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = canvasSize.width;
    final h = canvasSize.height;
    final horizon = horizonY;

    // Sarsıntı
    double shakeX = 0, shakeY = 0;
    if (state._shake > 0) {
      shakeX = sin(state._t * 47) * state._shake * 14;
      shakeY = cos(state._t * 39) * state._shake * 10;
    }
    canvas.save();
    canvas.translate(shakeX, shakeY);

    // Gökyüzü
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3D5A80), Color(0xFF98C1D9), Color(0xFFFFE5D9)],
      ).createShader(Rect.fromLTWH(0, 0, w, horizon));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizon), sky);

    // Güneş
    canvas.drawCircle(
      Offset(w * 0.82, horizon * 0.72),
      34,
      Paint()
        ..color = const Color(0xFFFFD60A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    canvas.drawCircle(
      Offset(w * 0.82, horizon * 0.72),
      24,
      Paint()..color = const Color(0xFFFFE66D),
    );

    // Deniz (iki yanda)
    final sea = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF4CC9F0), Color(0xFF0077B6)],
      ).createShader(Rect.fromLTWH(0, horizon, w, h - horizon));
    canvas.drawRect(Rect.fromLTWH(0, horizon, w, h - horizon), sea);
    // Dalga pırıltısı
    final wavePaint = Paint()..color = Colors.white24;
    for (var i = 0; i < 9; i++) {
      final wy = horizon + (h - horizon) * (i / 9) + sin(state._t * 1.6 + i) * 3;
      final ww = (i + 3) * 34.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset((i * 173 + state._t * 40) % (w + 200) - 100, wy),
          width: ww,
          height: 2.2,
        ),
        wavePaint,
      );
    }

    // Bulutlar (yavaşça sürüklenir)
    _paintClouds(canvas, w);

    // Adalar (denizde, paralaks)
    for (final isl in state._islands) {
      if (isl.z <= -2 || isl.z > _GameScreenState.viewDist) continue;
      _paintIsland(canvas, isl);
    }

    // Yol (pembe yamuk)
    final road = Path()
      ..moveTo(w / 2 - 26, horizon)
      ..lineTo(w / 2 + 26, horizon)
      ..lineTo(w / 2 + size.width * 0.72, h)
      ..lineTo(w / 2 - size.width * 0.72, h)
      ..close();
    final roadPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF9F0FA), Color(0xFFEAD9EE)],
      ).createShader(Rect.fromLTWH(0, horizon, w, h - horizon));
    canvas.drawPath(road, roadPaint);

    // Yol kenar çizgileri
    final curb = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xFFFFFFFF);
    canvas.drawLine(Offset(w / 2 - 26, horizon), Offset(w / 2 - size.width * 0.72, h), curb);
    canvas.drawLine(Offset(w / 2 + 26, horizon), Offset(w / 2 + size.width * 0.72, h), curb);

    // Hız çizgileri (yolda akan şerit)
    final dashPaint = Paint()..color = const Color(0xFFD8C6DE);
    for (var k = 0; k < 14; k++) {
      final z = ((k * 11.0) - (state._distance % 11)).clamp(0.0, 200.0);
      if (z <= 0.5) continue;
      final y = _yFor(z);
      final dashW = 30 * _scaleFor(z);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w / 2, y), width: dashW, height: 3 * _scaleFor(z) + 1),
          const Radius.circular(2),
        ),
        dashPaint,
      );
    }

    // --- Z'ye göre uzaktan yakına çiz ---
    // Duvarlar (dikenler)
    for (final wall in state._walls) {
      if (wall.z <= -2 || wall.z > _GameScreenState.viewDist) continue;
      _paintWall(canvas, wall);
    }
    // Kapılar
    for (final gate in state._gates) {
      if (gate.z <= -2 || gate.z > _GameScreenState.viewDist) continue;
      _paintGate(canvas, gate);
    }
    // Coinler
    for (final coin in state._coinList) {
      if (coin.z <= -2 || coin.z > _GameScreenState.viewDist) continue;
      _paintCoin(canvas, coin);
    }

    // Kalabalık
    _paintCrowd(canvas, w, h);

    // Parçacıklar (konfeti / kıvılcım)
    for (final p in state._particles) {
      final alpha = (1 - p.age / 1.0).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.size,
        Paint()..color = p.color.withOpacity(alpha),
      );
    }

    // Pop-up'lar (+60, -25...)
    for (final p in state._popups) {
      final alpha = (1 - p.age / 1.3).clamp(0.0, 1.0);
      final y = h * 0.72 - p.age * 55;
      final x = w / 2 + p.lane * (w * 0.30);
      final tp = TextPainter(
        text: TextSpan(
          text: p.text,
          style: TextStyle(
            color: p.color.withOpacity(alpha),
            fontSize: 30,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(offset: Offset(2, 2), color: Colors.black54)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y));
    }

    // Kırmızı hasar flaşı
    if (state._flash > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = Color.fromRGBO(255, 40, 40, (state._flash * 0.35).clamp(0.0, 0.4)),
      );
    }

    canvas.restore();

    // Hız vinyeti (hızlanınca kenarlar kararır)
    final v = ((state._speed - 10.5) / 6).clamp(0.0, 1.0);
    if (v > 0.01) {
      final vignette = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0),
          radius: 0.95,
          colors: [Colors.transparent, Colors.black.withOpacity(0.42 * v)],
          stops: const [0.62, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), vignette);
    }
  }

  void _paintClouds(Canvas canvas, double w) {
    final cloudPaint = Paint()..color = Colors.white.withOpacity(0.85);
    final specs = [
      [0.15, 0.06, 34.0, 1.0],
      [0.55, 0.16, 26.0, 0.75],
      [0.85, 0.05, 40.0, 1.15],
      [0.35, 0.20, 20.0, 0.6],
    ];
    for (final spec in specs) {
      final baseX = ((spec[0] as double) * w + state._t * 14) % (w + 260) - 130;
      final cy = (spec[1] as double) * size.height;
      final s = spec[2] as double;
      final a = spec[3] as double;
      final p = Paint()..color = cloudPaint.color.withOpacity(0.34 * a + 0.28);
      canvas.drawOval(Rect.fromCenter(center: Offset(baseX, cy), width: s * 2.1, height: s * 0.72), p);
      canvas.drawOval(Rect.fromCenter(center: Offset(baseX - s * 0.8, cy + s * 0.16), width: s * 1.3, height: s * 0.55), p);
      canvas.drawOval(Rect.fromCenter(center: Offset(baseX + s * 0.8, cy + s * 0.18), width: s * 1.25, height: s * 0.5), p);
    }
  }

  void _paintIsland(Canvas canvas, _IslandEnt isl) {
    final z = isl.z;
    final y = _yFor(z);
    final scale = _scaleFor(z);
    final offset = (_halfWFor(z) + 30 + 60 * scale) * (isl.left ? -1 : 1);
    final x = _xFor(z, 0) + offset;
    final r = 44 * scale + 8;

    // Ada gövdesi
    final hill = Path()
      ..moveTo(x - r, y)
      ..quadraticBezierTo(x, y - r * 1.5, x + r, y)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF2D6A4F));

    // Palmiye gövdesi
    final trunkTop = Offset(x, y - r * 1.28);
    canvas.drawLine(
      Offset(x, y - r * 0.7),
      trunkTop,
      Paint()
        ..color = const Color(0xFF5B3A1E)
        ..strokeWidth = 4.5 * scale + 1.5
        ..strokeCap = StrokeCap.round,
    );
    // Palmiye yaprakları
    final leafPaint = Paint()
      ..color = const Color(0xFF40916C)
      ..strokeWidth = 3.2 * scale + 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final ang = (i / 6) * pi * 2 + 0.4;
      final end = Offset(
        trunkTop.dx + cos(ang) * r * 0.62,
        trunkTop.dy + sin(ang) * r * 0.28 - 4 * scale,
      );
      canvas.drawLine(trunkTop, end, leafPaint);
    }
  }

  void _paintCrowd(Canvas canvas, double w, double h) {
    final groundY = h * 0.86;
    final cx = w / 2 + state._lane * (w * 0.31);
    final bounce = 1 + state._bounce * 0.35;
    final drawn = min(state._crowd, 110);
    final maxR = (34 + 30 * sqrt(min(state._crowd, 300) / 300)) * bounce;

    // Gölge
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, groundY + 10), width: maxR * 2.3, height: 18),
      Paint()..color = Colors.black38,
    );

    // Büyük kalabalık aurası
    if (state._crowd >= 60) {
      final pulse = 1 + sin(state._t * 4) * 0.08;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, groundY - 30), width: maxR * 2.6 * pulse, height: maxR * 2.2 * pulse),
        Paint()
          ..shader = RadialGradient(
            colors: [Colors.white.withOpacity(0.30), Colors.transparent],
          ).createShader(Rect.fromCenter(center: Offset(cx, groundY - 30), width: maxR * 2.6, height: maxR * 2.2)),
      );
    }

    const bodyColors = [Color(0xFF1E88E5), Color(0xFF2196F3), Color(0xFF1565C0)];
    const headColors = [Color(0xFF4FC3F7), Color(0xFF81D4FA), Color(0xFF29B6F6)];
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFF01579B);

    for (var i = drawn - 1; i >= 0; i--) {
      // Altın açı sarmalı
      final r = maxR * sqrt((i + 0.6) / drawn);
      final theta = i * 2.39996 + state._t * 0.15;
      final wobble = sin(state._t * 5.2 + i * 1.31) * 1.6;
      final ox = cos(theta) * r + wobble;
      final oy = sin(theta) * r * 0.55; // yassı küme
      final depth = ((oy + maxR * 0.55) / (maxR * 1.1)).clamp(0.0, 1.0); // 0=arka, 1=ön
      final heightVar = 0.9 + (i % 5) * 0.07;
      final fs = (0.62 + 0.55 * depth) * bounce * heightVar; // figür ölçeği
      final fx = cx + ox;
      final fy = groundY - 8 + oy;
      final shade = i % 3;

      // Bacaklar (koşma animasyonu)
      final legPhase = sin(state._t * 13 + i * 1.7) * 2.2 * fs;
      final legPaint = Paint()..color = const Color(0xFF0D47A1);
      canvas.drawRect(Rect.fromLTWH(fx - 3.4 * fs, fy - 7 * fs + legPhase, 2.6 * fs, 7 * fs), legPaint);
      canvas.drawRect(Rect.fromLTWH(fx + 0.8 * fs, fy - 7 * fs - legPhase, 2.6 * fs, 7 * fs), legPaint);

      // Gövde (kapsül)
      final bodyW = 8.6 * fs;
      final bodyH = 13 * fs;
      final bodyR = RRect.fromRectAndRadius(
        Rect.fromLTWH(fx - bodyW / 2, fy - 17 * fs, bodyW, bodyH),
        Radius.circular(bodyW / 2),
      );
      canvas.drawRRect(bodyR, Paint()..color = bodyColors[shade]);
      canvas.drawRRect(bodyR, outline);

      // Kollar (sallanır)
      final armSwing = sin(state._t * 13 + i * 1.7) * 4 * fs;
      final armPaint = Paint()
        ..color = bodyColors[shade]
        ..strokeWidth = 2.4 * fs
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(fx - bodyW / 2, fy - 14 * fs),
        Offset(fx - bodyW / 2 - 3.5 * fs, fy - 8 * fs + armSwing),
        armPaint,
      );
      canvas.drawLine(
        Offset(fx + bodyW / 2, fy - 14 * fs),
        Offset(fx + bodyW / 2 + 3.5 * fs, fy - 8 * fs - armSwing),
        armPaint,
      );

      // Baş
      canvas.drawCircle(Offset(fx, fy - 19.5 * fs), 4.6 * fs, Paint()..color = headColors[shade]);
      canvas.drawCircle(Offset(fx, fy - 19.5 * fs), 4.6 * fs, outline);

      // Ön sıradakilere kızgın kaşlar
      if (depth > 0.82) {
        final browPaint = Paint()
          ..color = const Color(0xFF01579B)
          ..strokeWidth = 1.1 * fs
          ..strokeCap = StrokeCap.round;
        final eyeY = fy - 20 * fs;
        canvas.drawLine(Offset(fx - 3.4 * fs, eyeY - 1.4 * fs), Offset(fx - 0.8 * fs, eyeY + 0.4 * fs), browPaint);
        canvas.drawLine(Offset(fx + 3.4 * fs, eyeY - 1.4 * fs), Offset(fx + 0.8 * fs, eyeY + 0.4 * fs), browPaint);
      }
    }
  }

  void _paintWall(Canvas canvas, _WallEnt wall) {
    final z = wall.z;
    final y = _yFor(z);
    final scale = _scaleFor(z);
    final x1 = _xFor(z, wall.laneA);
    final x2 = _xFor(z, wall.laneB);
    final height = 46 * scale + 8;

    // Gövde (dikenli bar)
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(x1, y - height, x2 - x1, height),
      Radius.circular(6 * scale + 2),
    );
    canvas.drawRRect(bar, Paint()..color = const Color(0xFF37474F));
    canvas.drawRRect(
      bar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale + 0.6
        ..color = const Color(0xFF102027),
    );

    // Dikenler
    final spikePaint = Paint()..color = const Color(0xFFB0BEC5);
    final spikeW = 12 * scale + 2;
    final spikeCount = ((x2 - x1) / spikeW).floor();
    for (var i = 0; i < spikeCount; i++) {
      final sx = x1 + i * spikeW + spikeW / 2;
      final path = Path()
        ..moveTo(sx - spikeW / 2, y - height)
        ..lineTo(sx, y - height - 12 * scale - 3)
        ..lineTo(sx + spikeW / 2, y - height)
        ..close();
      canvas.drawPath(path, spikePaint);
    }

    // Uyarı bandı
    if (scale > 0.35) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'DİKEN!',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: 11 * scale + 4,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((x1 + x2) / 2 - tp.width / 2, y - height / 2 - tp.height / 2));
    }
  }

  void _paintGate(Canvas canvas, _GateEnt gate) {
    final z = gate.z;
    final y = _yFor(z);
    final scale = _scaleFor(z);
    final halfW = _halfWFor(z);
    final centerX = _xFor(z, 0);
    final panelH = 62 * scale + 10;

    // Sol ve sağ panelleri çiz
    _paintGatePanel(canvas, centerX - halfW, centerX - 4, y, panelH, gate.leftKind, gate.leftLabel, scale);
    _paintGatePanel(canvas, centerX + 4, centerX + halfW, y, panelH, gate.rightKind, gate.rightLabel, scale);

    // Orta direk
    canvas.drawRect(
      Rect.fromLTWH(centerX - 4 * scale - 2, y - panelH, 8 * scale + 4, panelH),
      Paint()..color = const Color(0xFF263238),
    );
  }

  void _paintGatePanel(
    Canvas canvas,
    double x1,
    double x2,
    double y,
    double panelH,
    _GateKind kind,
    String label,
    double scale,
  ) {
    Color fill;
    switch (kind) {
      case _GateKind.add:
        fill = const Color(0xCC2962FF); // reklam mavisi
        break;
      case _GateKind.mul:
        fill = const Color(0xCCFF9F00); // altın x2
        break;
      case _GateKind.sub:
        fill = const Color(0xCCD50000); // kırmızı tehlike
        break;
    }
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x1 + 3, y - panelH, x2 - x1 - 6, panelH),
      Radius.circular(8 * scale + 2),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale + 0.8
        ..color = Colors.white.withOpacity(0.7),
    );

    if (scale > 0.16) {
      final fontSize = (34 * scale + 8).clamp(10.0, 46.0);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(offset: Offset(1.5, 1.5), color: Colors.black45)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((x1 + x2) / 2 - tp.width / 2, y - panelH / 2 - tp.height / 2),
      );
    }
  }

  void _paintCoin(Canvas canvas, _CoinEnt coin) {
    final z = coin.z;
    final y = _yFor(z) - 26 * _scaleFor(z);
    final x = _xFor(z, coin.lane);
    final r = (9 + 4 * sin(state._t * 5 + z)) * (_scaleFor(z) + 0.25);
    canvas.drawCircle(Offset(x, y), r, Paint()..color = const Color(0xFFFFC107));
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.28
        ..color = const Color(0xFF7A4E00),
    );
    // Parlak süpürme
    final sweep = (state._t * 2.6 + z * 0.05) % 2 - 1; // -1..1 döngü
    if (sweep.abs() < 0.5) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + sweep * r * 1.2, y - r * 0.25),
          width: r * 0.55,
          height: r * 0.9,
        ),
        Paint()..color = Colors.white.withOpacity(0.75 * (1 - sweep.abs() * 2)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) => true;
}
