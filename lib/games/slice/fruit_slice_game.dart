import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../core/arcade_game.dart';
import '../../core/fruit_art.dart';
import '../../core/prefs.dart';

class _Thrown {
  _Thrown(this.x, this.y, this.vx, this.vy, this.r, this.kind, this.spin);
  double x, y, vx, vy, r, spin;
  double angle = 0;
  final FruitKind? kind; // null = bomb
  bool get isBomb => kind == null;
}

class _Half {
  _Half(
    this.x,
    this.y,
    this.vx,
    this.vy,
    this.r,
    this.kind,
    this.angle,
    this.spin,
    this.side,
  );
  double x, y, vx, vy, r, angle, spin;
  final FruitKind kind;
  final int side;
}

class _Splat {
  _Splat(this.x, this.y, this.r, this.color, this.seed);
  final double x, y, r;
  final Color color;
  final int seed;
  double life = 1;
}

class _TrailPoint {
  _TrailPoint(this.p, this.t);
  final Offset p;
  final double t;
}

/// Swipe to slice flying fruit. Missing fruit costs a life; touching a bomb
/// ends the run.
class FruitSliceGame extends ArcadeGame with DragCallbacks {
  static const _kinds = [
    FruitKind.apple,
    FruitKind.orange,
    FruitKind.lemon,
    FruitKind.watermelon,
    FruitKind.peach,
    FruitKind.pear,
    FruitKind.melon,
    FruitKind.strawberry,
    FruitKind.grape,
    FruitKind.pineapple,
  ];

  @override
  String get gameId => 'slice';

  final List<_Thrown> _items = [];
  final List<_Half> _halves = [];
  final List<_Splat> _splats = [];
  final List<_TrailPoint> _trail = [];
  final Map<int, Offset> _blades = {};
  final List<double> _queue = [];
  final List<bool> _queueBomb = [];

  double _g = 900;
  double _baseR = 36;
  double _time = 0;
  double _elapsed = 0;
  double _spawnTimer = 1;
  double _flash = 0;
  int _combo = 0;
  double _lastSlice = 0;

  @override
  void layout(Vector2 size) {
    _g = size.y * 1.1;
    _baseR = math.min(size.x, size.y) * 0.085;
  }

  @override
  void resetGame() {
    _items.clear();
    _halves.clear();
    _splats.clear();
    _trail.clear();
    _queue.clear();
    _queueBomb.clear();
    _time = 0;
    _elapsed = 0;
    _spawnTimer = 0.8;
    _flash = 0;
    _combo = 0;
    lives.value = 3;
  }

  // ------------------------------------------------------------ spawning

  void _planWave() {
    final level = _elapsed / 25;
    final maxCount = math.min(2 + level.floor(), 6);
    final count = 1 + rnd.nextInt(maxCount);
    final bombChance = math.min(0.06 + _elapsed * 0.004, 0.3);
    final burstMode = rnd.nextDouble() < 0.5;
    for (var i = 0; i < count; i++) {
      _queue.add(burstMode ? 0 : i * (0.15 + rnd.nextDouble() * 0.2));
      _queueBomb.add(_elapsed > 6 && rnd.nextDouble() < bombChance);
    }
    _spawnTimer =
        math.max(0.9, 2.4 - _elapsed * 0.02) +
        count * 0.12 +
        rnd.nextDouble() * 0.4;
  }

  void _spawnOne(bool bomb) {
    final kind = bomb ? null : _kinds[rnd.nextInt(_kinds.length)];
    double r = _baseR;
    if (kind == FruitKind.watermelon || kind == FruitKind.pineapple) r *= 1.3;
    if (kind == FruitKind.strawberry || kind == FruitKind.grape) r *= 0.8;
    if (bomb) r *= 0.9;

    final x = size.x * (0.15 + rnd.nextDouble() * 0.7);
    final y = size.y + r;
    final h = size.y * (0.5 + rnd.nextDouble() * 0.32);
    final vy = -math.sqrt(2 * _g * h);
    final tUp = -vy / _g;
    final tx = size.x * (0.25 + rnd.nextDouble() * 0.5);
    final vx = (tx - x) / (tUp * 1.7);
    _items.add(_Thrown(x, y, vx, vy, r, kind, (rnd.nextDouble() - 0.5) * 6));
  }

  // -------------------------------------------------------------- update

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    if (!isOver) {
      _elapsed += dt;
      _spawnTimer -= dt;
      if (_spawnTimer <= 0) _planWave();
      for (var i = _queue.length - 1; i >= 0; i--) {
        _queue[i] -= dt;
        if (_queue[i] <= 0) {
          _spawnOne(_queueBomb[i]);
          _queue.removeAt(i);
          _queueBomb.removeAt(i);
        }
      }
    }

    for (var i = _items.length - 1; i >= 0; i--) {
      final f = _items[i];
      f.vy += _g * dt;
      f.x += f.vx * dt;
      f.y += f.vy * dt;
      f.angle += f.spin * dt;
      if (f.vy > 0 && f.y - f.r * 1.4 > size.y) {
        _items.removeAt(i);
        if (!f.isBomb && !isOver) _loseLife(f.x);
      }
    }

    for (var i = _halves.length - 1; i >= 0; i--) {
      final h = _halves[i];
      h.vy += _g * dt;
      h.x += h.vx * dt;
      h.y += h.vy * dt;
      h.angle += h.spin * dt;
      if (h.y - h.r > size.y) _halves.removeAt(i);
    }

    for (var i = _splats.length - 1; i >= 0; i--) {
      _splats[i].life -= dt * 0.35;
      if (_splats[i].life <= 0) _splats.removeAt(i);
    }

    _trail.removeWhere((p) => _time - p.t > 0.14);
    if (_flash > 0) _flash = math.max(0, _flash - dt * 1.5);

    if (_combo > 0 && _time - _lastSlice > 0.25) {
      if (_combo >= 3) {
        addScore(_combo);
        banner.value = 'Combo x$_combo  +$_combo';
        Future.delayed(const Duration(milliseconds: 1100), () {
          if (banner.value?.startsWith('Combo') ?? false) banner.value = null;
        });
      }
      _combo = 0;
    }
  }

  void _loseLife(double x) {
    lives.value = math.max(0, lives.value - 1);
    Haptics.medium();
    popText(
      Vector2(x.clamp(30, size.x - 30), size.y - 60),
      '✕',
      const Color(0xFFFF4D4D),
      fontSize: 40,
    );
    if (lives.value <= 0) endGame();
  }

  // --------------------------------------------------------------- input

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final p = event.canvasPosition.toOffset();
    _blades[event.pointerId] = p;
    _trail.add(_TrailPoint(p, _time));
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    final p = event.canvasEndPosition.toOffset();
    final last = _blades[event.pointerId];
    if (last != null) _cut(last, p);
    _blades[event.pointerId] = p;
    _trail.add(_TrailPoint(p, _time));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _blades.remove(event.pointerId);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _blades.remove(event.pointerId);
  }

  void _cut(Offset a, Offset b) {
    if (isOver) return;
    final d = b - a;
    if (d.distance < 3) return;
    for (var i = _items.length - 1; i >= 0; i--) {
      final f = _items[i];
      if (_distToSegment(Offset(f.x, f.y), a, b) < f.r) {
        _items.removeAt(i);
        _slice(f, math.atan2(d.dy, d.dx));
        if (isOver) return;
      }
    }
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    var t = len2 == 0 ? 0.0 : ((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2;
    t = t.clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  void _slice(_Thrown f, double dir) {
    if (f.isBomb) {
      _flash = 1;
      burst(
        Vector2(f.x, f.y),
        const Color(0xFFFFC107),
        count: 40,
        speed: 600,
        life: 0.9,
        radius: 7,
        gravity: 200,
      );
      burst(
        Vector2(f.x, f.y),
        const Color(0xFF616161),
        count: 25,
        speed: 380,
        life: 1.1,
        radius: 9,
        gravity: -60,
      );
      lives.value = 0;
      endGame();
      return;
    }
    final kind = f.kind!;
    final nx = -math.sin(dir) * 140;
    final ny = math.cos(dir) * 140;
    _halves
      ..add(
        _Half(
          f.x,
          f.y,
          f.vx * 0.5 - nx,
          f.vy * 0.5 - ny,
          f.r,
          kind,
          dir,
          -2 - rnd.nextDouble() * 3,
          -1,
        ),
      )
      ..add(
        _Half(
          f.x,
          f.y,
          f.vx * 0.5 + nx,
          f.vy * 0.5 + ny,
          f.r,
          kind,
          dir,
          2 + rnd.nextDouble() * 3,
          1,
        ),
      );
    final juice = FruitArt.juiceOf(kind);
    _splats.add(_Splat(f.x, f.y, f.r * 1.3, juice, rnd.nextInt(1 << 30)));
    if (_splats.length > 18) _splats.removeAt(0);
    burst(Vector2(f.x, f.y), juice, count: 16, speed: 320, radius: 5);
    addScore(1);
    _combo++;
    _lastSlice = _time;
    Haptics.light();
  }

  // -------------------------------------------------------------- render

  final Paint _paint = Paint()..isAntiAlias = true;

  @override
  void render(Canvas canvas) {
    paintBackground(
      canvas,
      size,
      const Color(0xFF3B2A4D),
      const Color(0xFF140C1F),
    );
    // Subtle wooden plank lines.
    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x14FFFFFF);
    final plank = size.x / 5;
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(Offset(plank * i, 0), Offset(plank * i, size.y), _paint);
    }
    _paint.style = PaintingStyle.fill;

    for (final s in _splats) {
      final r = math.Random(s.seed);
      _paint.color = s.color.withValues(alpha: 0.45 * s.life);
      canvas.drawCircle(Offset(s.x, s.y), s.r * 0.75, _paint);
      for (var i = 0; i < 7; i++) {
        final a = r.nextDouble() * math.pi * 2;
        final d = s.r * (0.7 + r.nextDouble() * 0.7);
        canvas.drawCircle(
          Offset(s.x + math.cos(a) * d, s.y + math.sin(a) * d),
          s.r * (0.08 + r.nextDouble() * 0.15),
          _paint,
        );
      }
    }

    for (final h in _halves) {
      FruitArt.drawHalf(canvas, h.x, h.y, h.r, h.kind, h.angle, h.side);
    }
    for (final f in _items) {
      if (f.isBomb) {
        FruitArt.drawBomb(canvas, f.x, f.y, f.r, _time, angle: f.angle * 0.3);
      } else {
        FruitArt.drawWhole(canvas, f.x, f.y, f.r, f.kind!, angle: f.angle);
      }
    }

    _renderTrail(canvas);
    super.render(canvas);

    if (_flash > 0) {
      _paint.color = Color.fromRGBO(255, 255, 255, _flash.clamp(0, 1) * 0.85);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _paint);
    }
  }

  void _renderTrail(Canvas canvas) {
    if (_trail.length < 2) return;
    _paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final n = _trail.length;
    for (var i = 1; i < n; i++) {
      final a = _trail[i - 1];
      final b = _trail[i];
      if ((b.p - a.p).distance > 140) continue; // different finger
      final k = i / n;
      _paint
        ..strokeWidth = 4 + 14 * k
        ..color = Color.fromRGBO(120, 220, 255, 0.35 * k);
      canvas.drawLine(a.p, b.p, _paint);
      _paint
        ..strokeWidth = 2 + 6 * k
        ..color = Color.fromRGBO(255, 255, 255, 0.95 * k);
      canvas.drawLine(a.p, b.p, _paint);
    }
    _paint.style = PaintingStyle.fill;
  }
}
