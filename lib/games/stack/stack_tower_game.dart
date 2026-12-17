import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../core/arcade_game.dart';
import '../../core/prefs.dart';

class _Slab {
  _Slab(this.x, this.w, this.level);
  double x, w;
  final int level;
}

class _Chunk {
  _Chunk(this.x, this.y, this.w, this.level, this.vx);
  double x, y, w, vx;
  double vy = 0, rot = 0;
  final int level;
  late final double spin = vx.sign * (1.5 + vx.abs() / 80);
}

class _Ring {
  _Ring(this.x, this.w, this.level);
  final double x, w;
  final int level;
  double t = 0;
}

/// Tap to drop the sliding block. Whatever hangs over the edge is cut off.
/// Land it perfectly to keep the width (and grow it back on streaks).
class StackTowerGame extends ArcadeGame with TapCallbacks {
  @override
  String get gameId => 'stack';

  final List<_Slab> _tower = [];
  final List<_Chunk> _chunks = [];
  final List<_Ring> _rings = [];

  late _Slab _moving;
  double _dir = 1;
  double _slabH = 30;
  double _groundY = 0;
  double _baseW = 200;
  double _cam = 0;
  double _hue = 0;
  int _perfect = 0;
  bool _started = false;
  bool _falling = false;

  @override
  void layout(Vector2 size) {
    _slabH = math.min(size.y / 20, 42);
    _groundY = size.y * 0.78;
    _baseW = size.x * 0.56;
  }

  @override
  void resetGame() {
    _tower
      ..clear()
      ..add(_Slab((size.x - _baseW) / 2, _baseW, 0));
    _chunks.clear();
    _rings.clear();
    _cam = 0;
    _perfect = 0;
    _hue = rnd.nextDouble() * 360;
    _started = false;
    _falling = false;
    _spawnNext();
    banner.value = 'Tap to drop the block';
  }

  double _worldY(int level) => _groundY - (level + 1) * _slabH;

  double get _speed => size.x * math.min(0.5 + _tower.length * 0.018, 1.35);

  void _spawnNext() {
    final top = _tower.last;
    final fromLeft = _tower.length.isOdd;
    _dir = fromLeft ? 1 : -1;
    _moving = _Slab(
      fromLeft ? -top.w * 0.6 : size.x - top.w * 0.4,
      top.w,
      top.level + 1,
    );
  }

  Color _color(int level, [double v = 0.95]) =>
      HSVColor.fromAHSV(1, (_hue + level * 8) % 360, 0.55, v).toColor();

  // ---------------------------------------------------------------- input

  @override
  void onTapDown(TapDownEvent event) => tap();

  /// Drop the moving block.
  void tap() {
    if (isOver || _falling) return;
    if (!_started) {
      _started = true;
      banner.value = null;
    }
    _drop();
  }

  void _drop() {
    final prev = _tower.last;
    final cur = _moving;
    final start = math.max(cur.x, prev.x);
    final end = math.min(cur.x + cur.w, prev.x + prev.w);
    final overlap = end - start;

    if (overlap <= 0) {
      _chunks.add(
        _Chunk(cur.x, _worldY(cur.level), cur.w, cur.level, _dir * 80),
      );
      _falling = true;
      endGame();
      return;
    }

    final diff = cur.x - prev.x;
    final tolerance = math.max(4.0, _slabH * 0.16);
    if (diff.abs() <= tolerance) {
      cur.x = prev.x;
      _perfect++;
      var w = prev.w;
      if (_perfect >= 3) {
        final grow = math.min(_slabH * 0.6, _baseW - w);
        if (grow > 0) {
          w += grow;
          cur.x -= grow / 2;
        }
      }
      cur.w = w;
      _rings.add(_Ring(cur.x, cur.w, cur.level));
      addScore(_perfect >= 2 ? 2 : 1);
      if (_perfect >= 2) {
        popText(
          Vector2(size.x / 2, _worldY(cur.level) + _cam - 20),
          'Perfect x$_perfect',
          const Color(0xFFFFFFFF),
          fontSize: 24,
        );
      }
      Haptics.medium();
    } else {
      _perfect = 0;
      final y = _worldY(cur.level);
      if (diff > 0) {
        _chunks.add(_Chunk(end, y, cur.x + cur.w - end, cur.level, 90));
      } else {
        _chunks.add(_Chunk(cur.x, y, start - cur.x, cur.level, -90));
      }
      cur
        ..x = start
        ..w = overlap;
      addScore(1);
      Haptics.light();
    }
    burst(
      Vector2(cur.x + cur.w / 2, _worldY(cur.level) + _cam + _slabH),
      _color(cur.level),
      count: 10,
      speed: 160,
      radius: 3.5,
      gravity: 400,
    );
    _tower.add(cur);
    _spawnNext();
  }

  // --------------------------------------------------------------- update

  @override
  void update(double dt) {
    super.update(dt);
    dt = math.min(dt, 1 / 30);

    if (!isOver) {
      final m = _moving;
      m.x += _dir * _speed * dt;
      final minX = -m.w * 0.6;
      final maxX = size.x - m.w * 0.4;
      if (m.x > maxX) {
        m.x = maxX;
        _dir = -1;
      } else if (m.x < minX) {
        m.x = minX;
        _dir = 1;
      }
    }

    final targetLevel = isOver ? _tower.length - 1 : _moving.level;
    final target = math.max(0.0, size.y * 0.42 - _worldY(targetLevel));
    _cam += (target - _cam) * math.min(1, dt * 5);

    for (var i = _chunks.length - 1; i >= 0; i--) {
      final c = _chunks[i];
      c.vy += size.y * 2.2 * dt;
      c.y += c.vy * dt;
      c.x += c.vx * dt;
      c.rot += c.spin * dt;
      if (c.y + _cam > size.y + 200) _chunks.removeAt(i);
    }
    for (var i = _rings.length - 1; i >= 0; i--) {
      _rings[i].t += dt * 2.2;
      if (_rings[i].t >= 1) _rings.removeAt(i);
    }
  }

  // --------------------------------------------------------------- render

  final Paint _paint = Paint()..isAntiAlias = true;

  void _drawSlab(Canvas c, double x, double y, double w, int level) {
    final h = _slabH;
    final dx = h * 0.35;
    final dy = h * 0.45;
    // Top face.
    _paint
      ..style = PaintingStyle.fill
      ..color = _color(level, 1.0);
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..lineTo(x + w, y)
        ..lineTo(x + w + dx, y - dy)
        ..lineTo(x + dx, y - dy)
        ..close(),
      _paint,
    );
    // Side face.
    _paint.color = _color(level, 0.62);
    c.drawPath(
      Path()
        ..moveTo(x + w, y)
        ..lineTo(x + w + dx, y - dy)
        ..lineTo(x + w + dx, y + h - dy)
        ..lineTo(x + w, y + h)
        ..close(),
      _paint,
    );
    // Front face.
    _paint.color = _color(level, 0.82);
    c.drawRect(Rect.fromLTWH(x, y, w, h), _paint);
  }

  @override
  void render(Canvas canvas) {
    final level = _tower.length;
    final topCol = HSVColor.fromAHSV(
      1,
      (_hue + level * 8 + 180) % 360,
      0.25,
      0.98,
    ).toColor();
    final botCol = HSVColor.fromAHSV(
      1,
      (_hue + level * 8 + 220) % 360,
      0.45,
      0.55,
    ).toColor();
    paintBackground(canvas, size, topCol, botCol);

    // Ground pedestal.
    final gy = _groundY + _cam;
    if (gy < size.y) {
      _paint.color = const Color(0x33000000);
      canvas.drawRect(
        Rect.fromLTWH(size.x * 0.1, gy, size.x * 0.8, size.y - gy),
        _paint,
      );
    }

    for (final s in _tower) {
      final y = _worldY(s.level) + _cam;
      if (y > size.y || y < -_slabH * 2) continue;
      _drawSlab(canvas, s.x, y, s.w, s.level);
    }

    if (!isOver) {
      _drawSlab(
        canvas,
        _moving.x,
        _worldY(_moving.level) + _cam,
        _moving.w,
        _moving.level,
      );
    }

    for (final c in _chunks) {
      canvas.save();
      canvas.translate(c.x + c.w / 2, c.y + _cam + _slabH / 2);
      canvas.rotate(c.rot);
      _drawSlab(canvas, -c.w / 2, -_slabH / 2, c.w, c.level);
      canvas.restore();
    }

    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final r in _rings) {
      final grow = r.t * _slabH * 0.8;
      _paint.color = Color.fromRGBO(255, 255, 255, 1 - r.t);
      canvas.drawRect(
        Rect.fromLTWH(
          r.x - grow,
          _worldY(r.level) + _cam - grow,
          r.w + grow * 2,
          _slabH + grow * 2,
        ),
        _paint,
      );
    }
    _paint.style = PaintingStyle.fill;

    super.render(canvas);
  }
}
