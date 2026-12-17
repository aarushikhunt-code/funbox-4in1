import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// All fruit graphics are drawn procedurally, so the game ships with no
/// image assets and looks crisp on every screen density.
enum FruitKind {
  cherry,
  strawberry,
  grape,
  lemon,
  orange,
  apple,
  peach,
  pear,
  pineapple,
  melon,
  watermelon,
}

enum _Pattern { plain, seeds, stripes, dimples, grid, net, crease }

enum _Top { none, stem, leaf, crown, spikes, twin }

class _Style {
  const _Style(this.skin, this.dark, this.flesh, this.pattern, this.top);
  final Color skin;
  final Color dark;
  final Color flesh;
  final _Pattern pattern;
  final _Top top;
}

const Map<FruitKind, _Style> _styles = {
  FruitKind.cherry: _Style(
    Color(0xFFE5243B),
    Color(0xFF8E0E22),
    Color(0xFFFF8A8A),
    _Pattern.plain,
    _Top.twin,
  ),
  FruitKind.strawberry: _Style(
    Color(0xFFFF3B5C),
    Color(0xFFB0102E),
    Color(0xFFFFB3C1),
    _Pattern.seeds,
    _Top.crown,
  ),
  FruitKind.grape: _Style(
    Color(0xFF9B5DE5),
    Color(0xFF4B1D8F),
    Color(0xFFD9C2FF),
    _Pattern.plain,
    _Top.stem,
  ),
  FruitKind.lemon: _Style(
    Color(0xFFFFE347),
    Color(0xFFD9A800),
    Color(0xFFFFF6B0),
    _Pattern.dimples,
    _Top.leaf,
  ),
  FruitKind.orange: _Style(
    Color(0xFFFF9F1C),
    Color(0xFFC75C00),
    Color(0xFFFFC56B),
    _Pattern.dimples,
    _Top.leaf,
  ),
  FruitKind.apple: _Style(
    Color(0xFFE63946),
    Color(0xFF8F1520),
    Color(0xFFFFF1C9),
    _Pattern.plain,
    _Top.leaf,
  ),
  FruitKind.peach: _Style(
    Color(0xFFFFB4A2),
    Color(0xFFE5737A),
    Color(0xFFFFD9A0),
    _Pattern.crease,
    _Top.leaf,
  ),
  FruitKind.pear: _Style(
    Color(0xFFC5E063),
    Color(0xFF7FA22B),
    Color(0xFFF7F7D0),
    _Pattern.dimples,
    _Top.stem,
  ),
  FruitKind.pineapple: _Style(
    Color(0xFFFFC93C),
    Color(0xFFC77800),
    Color(0xFFFFEB8A),
    _Pattern.grid,
    _Top.spikes,
  ),
  FruitKind.melon: _Style(
    Color(0xFFB8E986),
    Color(0xFF5E9E2F),
    Color(0xFFFFB870),
    _Pattern.net,
    _Top.stem,
  ),
  FruitKind.watermelon: _Style(
    Color(0xFF4CAF50),
    Color(0xFF1B5E20),
    Color(0xFFFF4D5E),
    _Pattern.stripes,
    _Top.none,
  ),
};

class FruitArt {
  FruitArt._();

  static final Paint _p = Paint()..isAntiAlias = true;
  static final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  /// Splash colour. Pale-fleshed fruit use their skin colour, otherwise the
  /// juice looks grey on dark backgrounds.
  static Color juiceOf(FruitKind k) => switch (k) {
    FruitKind.apple || FruitKind.pear => _styles[k]!.skin,
    _ => _styles[k]!.flesh,
  };
  static Color skinOf(FruitKind k) => _styles[k]!.skin;

  static Color _light(Color c, [double t = 0.45]) =>
      Color.lerp(c, const Color(0xFFFFFFFF), t)!;

  /// Draws a whole fruit centred at ([x], [y]) with radius [r].
  static void drawWhole(
    Canvas c,
    double x,
    double y,
    double r,
    FruitKind kind, {
    double angle = 0,
    bool face = false,
    double squash = 0,
  }) {
    final s = _styles[kind]!;
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    if (squash != 0) c.scale(1 + squash, 1 - squash);

    _drawTop(c, r, s);

    final circle = Rect.fromCircle(center: Offset.zero, radius: r);
    _p
      ..style = PaintingStyle.fill
      ..shader = ui.Gradient.radial(
        Offset(-r * 0.35, -r * 0.4),
        r * 1.5,
        [_light(s.skin), s.skin, s.dark],
        const [0.0, 0.45, 1.0],
      );
    c.drawCircle(Offset.zero, r, _p);
    _p.shader = null;

    c.save();
    c.clipPath(Path()..addOval(circle));
    _drawPattern(c, r, s);
    c.restore();

    // Shine.
    _p.color = const Color(0x66FFFFFF);
    c.save();
    c.translate(-r * 0.38, -r * 0.42);
    c.rotate(-0.6);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.55, height: r * 0.3),
      _p,
    );
    c.restore();

    if (face && r > 10) _drawFace(c, r);
    c.restore();
  }

  /// Draws one half of a sliced fruit. [side] is -1 (upper) or 1 (lower)
  /// in the fruit's local rotated frame.
  static void drawHalf(
    Canvas c,
    double x,
    double y,
    double r,
    FruitKind kind,
    double angle,
    int side,
  ) {
    final s = _styles[kind]!;
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    final e = r * 1.3;
    c.clipRect(
      side < 0 ? Rect.fromLTRB(-e, -e, e, 0) : Rect.fromLTRB(-e, 0, e, e),
    );
    _p
      ..style = PaintingStyle.fill
      ..shader = null
      ..color = s.dark;
    c.drawCircle(Offset.zero, r, _p);
    _p.color = s.skin;
    c.drawCircle(Offset.zero, r * 0.94, _p);
    _p.color = _light(s.flesh, 0.25);
    c.drawCircle(Offset.zero, r * 0.84, _p);
    _p.color = s.flesh;
    c.drawCircle(Offset.zero, r * 0.7, _p);

    switch (kind) {
      case FruitKind.watermelon:
        _p.color = const Color(0xFF2B1A12);
        for (var i = 0; i < 7; i++) {
          final a = math.pi * (i + 0.5) / 7 * (side < 0 ? -1 : 1);
          c.drawOval(
            Rect.fromCenter(
              center: Offset(math.cos(a) * r * 0.45, math.sin(a) * r * 0.45),
              width: r * 0.08,
              height: r * 0.14,
            ),
            _p,
          );
        }
      case FruitKind.orange || FruitKind.lemon:
        _stroke
          ..color = _light(s.flesh, 0.6)
          ..strokeWidth = r * 0.05;
        for (var i = 0; i < 8; i++) {
          final a = math.pi * 2 * i / 8;
          c.drawLine(
            Offset.zero,
            Offset(math.cos(a) * r * 0.7, math.sin(a) * r * 0.7),
            _stroke,
          );
        }
      case FruitKind.apple || FruitKind.pear:
        _p.color = const Color(0xFF4A2C17);
        c.drawOval(
          Rect.fromCenter(
            center: Offset(-r * 0.14, side * r * 0.08),
            width: r * 0.12,
            height: r * 0.2,
          ),
          _p,
        );
        c.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.14, side * r * 0.08),
            width: r * 0.12,
            height: r * 0.2,
          ),
          _p,
        );
      default:
        _p.color = _light(s.flesh, 0.5);
        c.drawCircle(Offset.zero, r * 0.18, _p);
    }
    c.restore();
  }

  /// A round cartoon bomb with a flickering fuse.
  static void drawBomb(
    Canvas c,
    double x,
    double y,
    double r,
    double time, {
    double angle = 0,
  }) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    // Fuse.
    _stroke
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = r * 0.12;
    final fuse = Path()
      ..moveTo(r * 0.3, -r * 0.95)
      ..quadraticBezierTo(r * 0.55, -r * 1.35, r * 0.9, -r * 1.25);
    c.drawPath(fuse, _stroke);
    // Cap.
    _p
      ..shader = null
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF555555);
    c.save();
    c.translate(r * 0.25, -r * 0.88);
    c.rotate(0.5);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r * 0.45, height: r * 0.3),
        Radius.circular(r * 0.06),
      ),
      _p,
    );
    c.restore();
    // Body.
    _p.shader = ui.Gradient.radial(
      Offset(-r * 0.35, -r * 0.35),
      r * 1.4,
      const [Color(0xFF6B6B7B), Color(0xFF26262E), Color(0xFF0A0A0E)],
      const [0.0, 0.5, 1.0],
    );
    c.drawCircle(Offset.zero, r, _p);
    _p.shader = null;
    _p.color = const Color(0x55FFFFFF);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.4, -r * 0.4),
        width: r * 0.45,
        height: r * 0.25,
      ),
      _p,
    );
    // Warning mark.
    _stroke
      ..color = const Color(0xFFFF3B30)
      ..strokeWidth = r * 0.16;
    c.drawLine(
      Offset(-r * 0.28, -r * 0.28),
      Offset(r * 0.28, r * 0.28),
      _stroke,
    );
    c.drawLine(
      Offset(r * 0.28, -r * 0.28),
      Offset(-r * 0.28, r * 0.28),
      _stroke,
    );
    // Spark.
    final flick = 0.7 + 0.3 * math.sin(time * 40);
    _p.color = const Color(0xFFFFEB3B);
    c.drawCircle(Offset(r * 0.92, -r * 1.27), r * 0.22 * flick, _p);
    _p.color = const Color(0xFFFF6D00);
    c.drawCircle(Offset(r * 0.92, -r * 1.27), r * 0.12 * flick, _p);
    c.restore();
  }

  // ----------------------------------------------------------- internals

  static void _drawTop(Canvas c, double r, _Style s) {
    switch (s.top) {
      case _Top.none:
        return;
      case _Top.stem:
        _stroke
          ..color = const Color(0xFF6D4C2F)
          ..strokeWidth = r * 0.1;
        c.drawLine(Offset(0, -r * 0.85), Offset(r * 0.1, -r * 1.2), _stroke);
      case _Top.leaf:
        _stroke
          ..color = const Color(0xFF6D4C2F)
          ..strokeWidth = r * 0.09;
        c.drawLine(Offset(0, -r * 0.85), Offset(-r * 0.04, -r * 1.15), _stroke);
        _leaf(c, Offset(0, -r * 1.05), r * 0.42, -0.5);
      case _Top.twin:
        _stroke
          ..color = const Color(0xFF3E7B27)
          ..strokeWidth = r * 0.08;
        final p = Path()
          ..moveTo(0, -r * 0.9)
          ..quadraticBezierTo(r * 0.1, -r * 1.5, r * 0.55, -r * 1.65);
        c.drawPath(p, _stroke);
        _leaf(c, Offset(r * 0.5, -r * 1.62), r * 0.38, 0.4);
      case _Top.crown:
        for (var i = 0; i < 5; i++) {
          final a = -math.pi / 2 + (i - 2) * 0.55;
          c.save();
          c.translate(0, -r * 0.78);
          c.rotate(a + math.pi / 2);
          _p
            ..shader = null
            ..color = i.isEven
                ? const Color(0xFF2E8B3A)
                : const Color(0xFF43A047);
          final leaf = Path()
            ..moveTo(-r * 0.12, 0)
            ..quadraticBezierTo(0, -r * 0.55, r * 0.12, 0)
            ..close();
          c.drawPath(leaf, _p);
          c.restore();
        }
      case _Top.spikes:
        for (var i = 0; i < 7; i++) {
          final a = (i - 3) * 0.28;
          c.save();
          c.translate(0, -r * 0.82);
          c.rotate(a);
          _p
            ..shader = null
            ..color = i.isEven
                ? const Color(0xFF2E7D32)
                : const Color(0xFF66BB6A);
          final len = r * (0.75 - (i - 3).abs() * 0.1);
          final spike = Path()
            ..moveTo(-r * 0.1, 0)
            ..lineTo(0, -len)
            ..lineTo(r * 0.1, 0)
            ..close();
          c.drawPath(spike, _p);
          c.restore();
        }
    }
  }

  static void _leaf(Canvas c, Offset at, double size, double rot) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(rot);
    _p
      ..shader = null
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF43A047);
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size * 0.5, -size * 0.45, size, 0)
      ..quadraticBezierTo(size * 0.5, size * 0.45, 0, 0)
      ..close();
    c.drawPath(p, _p);
    _stroke
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = size * 0.07;
    c.drawLine(Offset.zero, Offset(size * 0.85, 0), _stroke);
    c.restore();
  }

  static void _drawPattern(Canvas c, double r, _Style s) {
    switch (s.pattern) {
      case _Pattern.plain:
        return;
      case _Pattern.seeds:
        _p.color = const Color(0xFFFFF59D);
        for (var row = -3; row <= 3; row++) {
          for (var col = -3; col <= 3; col++) {
            final ox = (col + (row.isOdd ? 0.5 : 0)) * r * 0.3;
            final oy = row * r * 0.27 + r * 0.05;
            if (ox * ox + oy * oy > r * r * 0.7) continue;
            c.drawOval(
              Rect.fromCenter(
                center: Offset(ox, oy),
                width: r * 0.06,
                height: r * 0.1,
              ),
              _p,
            );
          }
        }
      case _Pattern.stripes:
        _stroke
          ..color = s.dark.withValues(alpha: 0.85)
          ..strokeWidth = r * 0.17;
        for (var i = -2; i <= 2; i++) {
          final x = i * r * 0.42;
          final p = Path()
            ..moveTo(x * 0.6, -r)
            ..quadraticBezierTo(x * 1.25 + r * 0.06, 0, x * 0.6, r);
          c.drawPath(p, _stroke);
        }
      case _Pattern.dimples:
        _p.color = _light(s.skin, 0.35).withValues(alpha: 0.55);
        for (var i = 0; i < 14; i++) {
          final a = i * 2.399;
          final d = r * 0.85 * math.sqrt((i + 0.5) / 14);
          c.drawCircle(Offset(math.cos(a) * d, math.sin(a) * d), r * 0.035, _p);
        }
      case _Pattern.grid:
        _stroke
          ..color = s.dark.withValues(alpha: 0.7)
          ..strokeWidth = r * 0.06;
        for (var i = -4; i <= 4; i++) {
          final o = i * r * 0.38;
          c.drawLine(Offset(o - r, -r), Offset(o + r, r), _stroke);
          c.drawLine(Offset(o + r, -r), Offset(o - r, r), _stroke);
        }
      case _Pattern.net:
        _stroke
          ..color = const Color(0x88F1F8E9)
          ..strokeWidth = r * 0.035;
        for (var i = -3; i <= 3; i++) {
          final o = i * r * 0.32;
          final p1 = Path()
            ..moveTo(o - r * 0.2, -r)
            ..quadraticBezierTo(o + r * 0.25, 0, o - r * 0.1, r);
          c.drawPath(p1, _stroke);
          final p2 = Path()
            ..moveTo(-r, o + r * 0.1)
            ..quadraticBezierTo(0, o - r * 0.25, r, o + r * 0.15);
          c.drawPath(p2, _stroke);
        }
      case _Pattern.crease:
        _stroke
          ..color = s.dark.withValues(alpha: 0.6)
          ..strokeWidth = r * 0.06;
        final p = Path()
          ..moveTo(r * 0.05, -r * 0.9)
          ..quadraticBezierTo(r * 0.45, 0, r * 0.1, r * 0.85);
        c.drawPath(p, _stroke);
    }
  }

  static void _drawFace(Canvas c, double r) {
    _p
      ..shader = null
      ..color = const Color(0xFF2B1B17);
    c.drawCircle(Offset(-r * 0.28, r * 0.02), r * 0.09, _p);
    c.drawCircle(Offset(r * 0.28, r * 0.02), r * 0.09, _p);
    _p.color = const Color(0xFFFFFFFF);
    c.drawCircle(Offset(-r * 0.25, -r * 0.01), r * 0.03, _p);
    c.drawCircle(Offset(r * 0.31, -r * 0.01), r * 0.03, _p);
    _p.color = const Color(0x55FF5277);
    c.drawCircle(Offset(-r * 0.45, r * 0.2), r * 0.1, _p);
    c.drawCircle(Offset(r * 0.45, r * 0.2), r * 0.1, _p);
    _stroke
      ..color = const Color(0xFF2B1B17)
      ..strokeWidth = r * 0.06;
    c.drawArc(
      Rect.fromCenter(
        center: Offset(0, r * 0.16),
        width: r * 0.28,
        height: r * 0.2,
      ),
      0.2,
      math.pi - 0.4,
      false,
      _stroke,
    );
  }
}
