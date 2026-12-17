import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/arcade_game.dart';
import '../core/fruit_art.dart';
import '../core/game_shell.dart';
import '../core/prefs.dart';
import '../games/blocks/block_puzzle_game.dart';
import '../games/merge/fruit_merge_game.dart';
import '../games/slice/fruit_slice_game.dart';
import '../games/stack/stack_tower_game.dart';
import 'how_to_play.dart';
import 'settings_screen.dart';

class _Entry {
  const _Entry(
    this.id,
    this.title,
    this.subtitle,
    this.colors,
    this.icon,
    this.create,
  );
  final String id;
  final String title;
  final String subtitle;
  final List<Color> colors;
  final CustomPainter icon;
  final ArcadeGame Function() create;
}

final _entries = <_Entry>[
  _Entry(
    'slice',
    'Fruit Slash',
    'Swipe to slice, dodge bombs',
    const [Color(0xFFFF5F6D), Color(0xFFB0306A)],
    _SliceIcon(),
    FruitSliceGame.new,
  ),
  _Entry(
    'merge',
    'Fruit Merge',
    'Match fruits, grow a melon',
    const [Color(0xFFFFB347), Color(0xFFE0692E)],
    _MergeIcon(),
    FruitMergeGame.new,
  ),
  _Entry(
    'blocks',
    'Block Fit',
    'Fill lines on the 8×8 board',
    const [Color(0xFF4FACFE), Color(0xFF3A47D5)],
    _BlocksIcon(),
    BlockPuzzleGame.new,
  ),
  _Entry(
    'stack',
    'Stack Up',
    'Tap in time, build up high',
    const [Color(0xFF43E97B), Color(0xFF13A08A)],
    _StackIcon(),
    StackTowerGame.new,
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _open(_Entry e) async {
    Haptics.select();
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) =>
            GameShell(title: e.title, accent: e.colors.first, create: e.create),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.96, end: 1.0).animate(a),
            child: child,
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B1055), Color(0xFF1A1A40), Color(0xFF0F0C29)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(child: _Logo()),
                    IconButton(
                      tooltip: 'How to play',
                      onPressed: _help,
                      icon: const Icon(
                        Icons.help_outline_rounded,
                        color: Colors.white70,
                        size: 28,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: _settings,
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: Colors.white70,
                        size: 28,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final ratio =
                          (box.maxWidth / 2 - 7) /
                          math.max(1, box.maxHeight / 2 - 7);
                      return GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: ratio.clamp(0.62, 1.1),
                        children: [
                          for (final e in _entries)
                            _GameCard(entry: e, onTap: () => _open(e)),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _settings() async {
    Haptics.select();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (mounted) setState(() {}); // best scores may have been reset
  }

  void _help() {
    Haptics.select();
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const HowToPlayScreen()));
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [Color(0xFFFFD54F), Color(0xFFFF6E7F), Color(0xFF7C4DFF)],
          ).createShader(r),
          child: const Text(
            'FUN BOX',
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              height: 1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '4 games in 1',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class _GameCard extends StatefulWidget {
  const _GameCard({required this.entry, required this.onTap});

  final _Entry entry;
  final VoidCallback onTap;

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final best = Prefs.best(e.id);
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: e.colors,
            ),
            boxShadow: [
              BoxShadow(
                color: e.colors.last.withValues(alpha: 0.5),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(painter: e.icon),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                e.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                e.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFFFD54F),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$best',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- icons

class _SliceIcon extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    FruitArt.drawHalf(
      canvas,
      s * 0.42,
      s * 0.55,
      s * 0.3,
      FruitKind.watermelon,
      -0.5,
      -1,
    );
    FruitArt.drawHalf(
      canvas,
      s * 0.55,
      s * 0.62,
      s * 0.3,
      FruitKind.watermelon,
      -0.5,
      1,
    );
    FruitArt.drawWhole(canvas, s * 0.8, s * 0.25, s * 0.13, FruitKind.orange);
    final p = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.035;
    canvas.drawLine(Offset(s * 0.1, s * 0.85), Offset(s * 0.9, s * 0.35), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MergeIcon extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    FruitArt.drawWhole(
      canvas,
      s * 0.5,
      s * 0.62,
      s * 0.3,
      FruitKind.watermelon,
      face: true,
    );
    FruitArt.drawWhole(
      canvas,
      s * 0.2,
      s * 0.3,
      s * 0.13,
      FruitKind.cherry,
      face: true,
    );
    FruitArt.drawWhole(
      canvas,
      s * 0.8,
      s * 0.28,
      s * 0.16,
      FruitKind.orange,
      face: true,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BlocksIcon extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    const pattern = ['XX.', 'XXX', '.XX'];
    const colors = [
      Color(0xFFFFD43B),
      Color(0xFFFF6B6B),
      Color(0xFF69DB7C),
      Color(0xFF9775FA),
    ];
    final c = s * 0.26;
    final o = (s - c * 3) / 2;
    var k = 0;
    final p = Paint();
    for (var y = 0; y < 3; y++) {
      for (var x = 0; x < 3; x++) {
        if (pattern[y][x] != 'X') continue;
        final r = Rect.fromLTWH(o + x * c, o + y * c, c, c).deflate(2);
        p.color = Color.lerp(colors[k % 4], Colors.black, 0.25)!;
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(c * 0.18)),
          p,
        );
        p.color = colors[k % 4];
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(r.left, r.top, r.right, r.bottom - c * 0.1),
            Radius.circular(c * 0.18),
          ),
          p,
        );
        k++;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StackIcon extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final h = s * 0.13;
    final p = Paint();
    const offsets = [0.0, 0.03, -0.02, 0.04, 0.0];
    for (var i = 0; i < 5; i++) {
      final w = s * (0.62 - i * 0.04);
      final x = (s - w) / 2 + offsets[i] * s;
      final y = s * 0.82 - (i + 1) * h;
      final hue = (150 + i * 18) % 360;
      final dx = h * 0.35, dy = h * 0.45;
      p.color = HSVColor.fromAHSV(1, hue.toDouble(), 0.55, 1).toColor();
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + w, y)
          ..lineTo(x + w + dx, y - dy)
          ..lineTo(x + dx, y - dy)
          ..close(),
        p,
      );
      p.color = HSVColor.fromAHSV(1, hue.toDouble(), 0.55, 0.62).toColor();
      canvas.drawPath(
        Path()
          ..moveTo(x + w, y)
          ..lineTo(x + w + dx, y - dy)
          ..lineTo(x + w + dx, y + h - dy)
          ..lineTo(x + w, y + h)
          ..close(),
        p,
      );
      p.color = HSVColor.fromAHSV(1, hue.toDouble(), 0.55, 0.82).toColor();
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
