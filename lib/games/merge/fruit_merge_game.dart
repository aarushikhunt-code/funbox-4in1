import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../core/arcade_game.dart';
import '../../core/fruit_art.dart';
import '../../core/prefs.dart';

class _Ball {
  _Ball(this.x, this.y, this.tier, this.r);
  double x, y, r;
  double vx = 0, vy = 0;
  double angle = 0;
  double age = 0;
  double pop = 0; // spawn scale animation
  final int tier;
  bool dead = false;
}

/// Drop fruit into the jar; two identical fruits merge into the next size.
/// The run ends when the jar overflows above the line.
class FruitMergeGame extends ArcadeGame with DragCallbacks, TapCallbacks {
  static const tiers = FruitKind.values; // cherry .. watermelon
  static const _radiusUnits = [
    0.95,
    1.25,
    1.6,
    1.95,
    2.35,
    2.8,
    3.25,
    3.75,
    4.3,
    4.95,
    5.7,
  ];

  @override
  String get gameId => 'merge';

  final List<_Ball> _balls = [];

  double _u = 18;
  late Rect _box;
  double _dropY = 0;
  double _g = 1500;

  double _aimX = 0;
  int _current = 0;
  int _next = 0;
  double _cooldown = 0;
  double _danger = 0;
  double _time = 0;
  int _biggest = 0;

  double _r(int tier) => _radiusUnits[tier] * _u;

  @override
  void layout(Vector2 size) {
    final bottom = size.y - bottomInset - 18;
    final maxW = size.x - 24;
    _u = math.min(maxW / 20, (bottom - hudHeight - 50) / 31.5);
    final top = hudHeight + 50 + _u * 5.5;
    final w = _u * 20;
    _box = Rect.fromLTRB((size.x - w) / 2, top, (size.x + w) / 2, bottom);
    _dropY = top - _u * 2.8;
    _g = _u * 95;
    _aimX = _aimX == 0 ? _box.center.dx : _aimX.clamp(_box.left, _box.right);
  }

  @override
  void resetGame() {
    _balls.clear();
    _current = rnd.nextInt(3);
    _next = rnd.nextInt(4);
    _cooldown = 0;
    _danger = 0;
    _biggest = 0;
    _aimX = _box.center.dx;
  }

  // ---------------------------------------------------------------- input

  void _aim(double x) {
    final r = _r(_current);
    _aimX = x.clamp(_box.left + r + 1, _box.right - r - 1);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _aim(event.canvasPosition.x);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) => _aim(event.canvasEndPosition.x);

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _drop();
  }

  @override
  void onTapUp(TapUpEvent event) => dropAt(event.canvasPosition.x);

  /// Aim at [x] and drop the held fruit.
  void dropAt(double x) {
    _aim(x);
    _drop();
  }

  void _drop() {
    if (isOver || _cooldown > 0) return;
    final r = _r(_current);
    _aim(_aimX);
    _balls.add(_Ball(_aimX, _dropY, _current, r)..pop = 1);
    _current = _next;
    _next = rnd.nextInt(5);
    _cooldown = 0.5;
    Haptics.select();
  }

  // --------------------------------------------------------------- update

  @override
  void update(double dt) {
    super.update(dt);
    dt = math.min(dt, 1 / 30);
    _time += dt;
    if (_cooldown > 0) _cooldown -= dt;

    const steps = 8;
    final h = dt / steps;
    for (var s = 0; s < steps; s++) {
      _step(h);
    }
    _balls.removeWhere((b) => b.dead);

    var above = false;
    for (final b in _balls) {
      b.age += dt;
      if (b.pop > 0) b.pop = math.max(0, b.pop - dt * 6);
      b.angle += b.vx / b.r * dt;
      if (b.age > 1.5 && b.y - b.r < _box.top) above = true;
    }
    if (above && !isOver) {
      _danger += dt;
      if (_danger > 2.5) endGame();
    } else {
      _danger = math.max(0, _danger - dt * 2);
    }
  }

  void _step(double h) {
    final n = _balls.length;
    for (final b in _balls) {
      b.vy += _g * h;
      b.vx *= 1 - 0.4 * h;
      b.vy *= 1 - 0.1 * h;
      b.x += b.vx * h;
      b.y += b.vy * h;
    }

    for (var iter = 0; iter < 2; iter++) {
      for (var i = 0; i < n; i++) {
        final a = _balls[i];
        if (a.dead) continue;
        for (var j = i + 1; j < n; j++) {
          final b = _balls[j];
          if (b.dead) continue;
          final dx = b.x - a.x;
          final dy = b.y - a.y;
          final minD = a.r + b.r;
          final d2 = dx * dx + dy * dy;
          if (d2 >= minD * minD) continue;

          if (a.tier == b.tier && !isOver) {
            _merge(a, b);
            continue;
          }

          final d = math.sqrt(d2) + 1e-6;
          final nx = dx / d;
          final ny = dy / d;
          final overlap = minD - d;
          final ma = a.r * a.r;
          final mb = b.r * b.r;
          final tot = ma + mb;
          a.x -= nx * overlap * (mb / tot);
          a.y -= ny * overlap * (mb / tot);
          b.x += nx * overlap * (ma / tot);
          b.y += ny * overlap * (ma / tot);

          final rv = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny;
          if (rv < 0) {
            final jImp = -(1.15) * rv / (1 / ma + 1 / mb);
            a.vx -= jImp * nx / ma;
            a.vy -= jImp * ny / ma;
            b.vx += jImp * nx / mb;
            b.vy += jImp * ny / mb;
            // Tangential friction so stacks settle.
            final tx = -ny, ty = nx;
            final rt = (b.vx - a.vx) * tx + (b.vy - a.vy) * ty;
            final f = rt * 0.08;
            a.vx += f * tx * (mb / tot);
            a.vy += f * ty * (mb / tot);
            b.vx -= f * tx * (ma / tot);
            b.vy -= f * ty * (ma / tot);
          }
        }
      }

      for (final b in _balls) {
        if (b.x - b.r < _box.left) {
          b.x = _box.left + b.r;
          if (b.vx < 0) b.vx = -b.vx * 0.2;
        } else if (b.x + b.r > _box.right) {
          b.x = _box.right - b.r;
          if (b.vx > 0) b.vx = -b.vx * 0.2;
        }
        if (b.y + b.r > _box.bottom) {
          b.y = _box.bottom - b.r;
          if (b.vy > 0) b.vy = -b.vy * 0.15;
          b.vx *= 0.985;
        }
      }
    }
  }

  void _merge(_Ball a, _Ball b) {
    a.dead = true;
    b.dead = true;
    final x = (a.x * a.r + b.x * b.r) / (a.r + b.r);
    final y = (a.y * a.r + b.y * b.r) / (a.r + b.r);
    final t = a.tier + 1;
    final at = Vector2(x, y);
    if (t >= tiers.length) {
      addScore(100);
      burst(at, const Color(0xFFFFEB3B), count: 50, speed: 600, radius: 7);
      popText(at, '+100', const Color(0xFFFFEB3B), fontSize: 34);
      banner.value = 'MEGA MELON!';
      Future.delayed(const Duration(seconds: 2), () {
        if (banner.value == 'MEGA MELON!') banner.value = null;
      });
      Haptics.heavy();
      return;
    }
    final nb = _Ball(x, y, t, _r(t))
      ..vx = (a.vx + b.vx) / 2
      ..vy = (a.vy + b.vy) / 2 - _u * 6
      ..pop = 1;
    _balls.add(nb);
    final points = t * (t + 1) ~/ 2;
    addScore(points);
    final kind = tiers[t];
    burst(at, FruitArt.juiceOf(kind), count: 10 + t * 2, speed: 180 + t * 30);
    popText(at, '+$points', const Color(0xFFFFFFFF));
    if (t > _biggest) {
      _biggest = t;
      if (t >= 5) {
        final name = kind.name[0].toUpperCase() + kind.name.substring(1);
        banner.value = 'New: $name!';
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (banner.value == 'New: $name!') banner.value = null;
        });
      }
    }
    t >= 6 ? Haptics.medium() : Haptics.light();
  }

  // --------------------------------------------------------------- render

  final Paint _paint = Paint()..isAntiAlias = true;
  final TextPainter _nextLabel = TextPainter(
    text: const TextSpan(
      text: 'NEXT',
      style: TextStyle(
        color: Color(0xCCFFFFFF),
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 2,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void render(Canvas canvas) {
    paintBackground(
      canvas,
      size,
      const Color(0xFFFFE0B2),
      const Color(0xFFFFAB91),
    );

    // Jar.
    final jar = RRect.fromRectAndCorners(
      _box.inflate(6),
      bottomLeft: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0x40FFFFFF);
    canvas.drawRRect(jar, _paint);
    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xFF8D5524);
    final jarPath = Path()
      ..moveTo(jar.left, jar.top - 10)
      ..lineTo(jar.left, jar.bottom - 22)
      ..quadraticBezierTo(jar.left, jar.bottom, jar.left + 22, jar.bottom)
      ..lineTo(jar.right - 22, jar.bottom)
      ..quadraticBezierTo(jar.right, jar.bottom, jar.right, jar.bottom - 22)
      ..lineTo(jar.right, jar.top - 10);
    canvas.drawPath(jarPath, _paint);

    // Danger line.
    final pulse = _danger > 0 ? 0.5 + 0.5 * math.sin(_time * 14) : 0.0;
    _paint
      ..strokeWidth = 3
      ..color = Color.lerp(
        const Color(0x55D84315),
        const Color(0xFFFF1744),
        pulse,
      )!;
    for (var x = _box.left; x < _box.right; x += 18) {
      canvas.drawLine(
        Offset(x, _box.top),
        Offset(math.min(x + 10, _box.right), _box.top),
        _paint,
      );
    }

    // Aim guide + held fruit.
    if (!isOver) {
      final r = _r(_current);
      _paint
        ..strokeWidth = 2
        ..color = const Color(0x55FFFFFF);
      for (var y = _dropY + r + 6; y < _box.bottom; y += 16) {
        canvas.drawLine(Offset(_aimX, y), Offset(_aimX, y + 8), _paint);
      }
      _paint.style = PaintingStyle.fill;
      if (_cooldown <= 0) {
        FruitArt.drawWhole(
          canvas,
          _aimX,
          _dropY,
          r,
          tiers[_current],
          face: true,
        );
      } else {
        final k = 1 - (_cooldown / 0.5).clamp(0.0, 1.0);
        FruitArt.drawWhole(
          canvas,
          _aimX,
          _dropY,
          r * k,
          tiers[_current],
          face: true,
        );
      }
    }

    // Next preview.
    final rowY = hudHeight + 18.0;
    final panel = Rect.fromLTWH(size.x - 104, rowY - 20, 92, 40);
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0x33000000);
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, const Radius.circular(14)),
      _paint,
    );
    _nextLabel.paint(
      canvas,
      Offset(panel.left + 10, rowY - _nextLabel.height / 2),
    );
    FruitArt.drawWhole(canvas, panel.right - 24, rowY + 2, 13, tiers[_next]);

    // Evolution strip.
    var ex = 14.0;
    for (var i = 0; i < tiers.length; i++) {
      final rr = 6.0 + i * 0.6;
      if (ex + rr * 2 > panel.left - 8) break;
      FruitArt.drawWhole(canvas, ex + rr, rowY + 3, rr, tiers[i]);
      ex += rr * 2 + 3;
    }

    for (final b in _balls) {
      final s = b.pop > 0 ? 1 - b.pop * 0.35 : 1.0;
      FruitArt.drawWhole(
        canvas,
        b.x,
        b.y,
        b.r * s,
        tiers[b.tier],
        angle: b.angle,
        face: true,
      );
    }

    super.render(canvas);
  }
}
