import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/widgets.dart';

import 'prefs.dart';

/// Common base for every mini game: score, lives, game-over state and restart.
/// The Flutter HUD (see GameShell) listens to the notifiers exposed here.
abstract class ArcadeGame extends FlameGame {
  final ValueNotifier<int> score = ValueNotifier(0);

  /// Remaining lives, or -1 when the game has no lives.
  final ValueNotifier<int> lives = ValueNotifier(-1);
  final ValueNotifier<bool> over = ValueNotifier(false);

  /// Short message shown in the middle of the HUD (combo, hints...).
  final ValueNotifier<String?> banner = ValueNotifier(null);

  final math.Random rnd = math.Random();

  /// Space covered by the Flutter HUD at the top (set by GameShell).
  double hudHeight = 110;

  /// System gesture / navigation area at the bottom (set by GameShell).
  double bottomInset = 0;

  /// Storage key for the best score.
  String get gameId;

  bool get isOver => over.value;

  /// Arrange everything for the current [size]. Called on first size and on resize.
  void layout(Vector2 size);

  /// Put the game back into its starting state.
  void resetGame();

  void addScore(int points) => score.value += points;

  void endGame() {
    if (over.value) return;
    Haptics.heavy();
    over.value = true;
  }

  void restart() {
    for (final p in children.whereType<ParticleSystemComponent>().toList()) {
      p.removeFromParent();
    }
    score.value = 0;
    banner.value = null;
    over.value = false;
    resetGame();
    if (paused) resumeEngine();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    layout(size);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // resetGame() updates the HUD notifiers. onGameResize/onLoad can run while
    // Flutter is still building the widget tree, so start the game on the
    // next event-loop turn instead.
    await Future<void>.delayed(Duration.zero);
    resetGame();
  }

  // ---------------------------------------------------------------- effects

  /// A burst of fading droplets, used for juice / sparks / debris.
  void burst(
    Vector2 at,
    Color color, {
    int count = 14,
    double speed = 260,
    double life = 0.6,
    double radius = 4,
    double gravity = 700,
  }) {
    final paint = Paint();
    add(
      ParticleSystemComponent(
        priority: 10,
        particle: Particle.generate(
          count: count,
          lifespan: life,
          generator: (i) {
            final a = rnd.nextDouble() * math.pi * 2;
            final s = speed * (0.25 + rnd.nextDouble() * 0.75);
            final r = radius * (0.5 + rnd.nextDouble());
            return AcceleratedParticle(
              position: at.clone(),
              speed: Vector2(math.cos(a) * s, math.sin(a) * s),
              acceleration: Vector2(0, gravity),
              child: ComputedParticle(
                renderer: (canvas, particle) {
                  final t = particle.progress;
                  paint.color = color.withValues(alpha: (1 - t).clamp(0, 1));
                  canvas.drawCircle(Offset.zero, r * (1 - t * 0.6), paint);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  /// Floating "+N" text that rises and fades.
  void popText(Vector2 at, String text, Color color, {double fontSize = 26}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(blurRadius: 4, color: Color(0x99000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    add(
      ParticleSystemComponent(
        priority: 20,
        particle: MovingParticle(
          from: at.clone(),
          to: at + Vector2(0, -70),
          lifespan: 0.9,
          child: ComputedParticle(
            renderer: (canvas, particle) {
              final t = particle.progress;
              canvas.save();
              final s = t < 0.15 ? 0.6 + t / 0.15 * 0.4 : 1.0;
              canvas.scale(s);
              canvas.saveLayer(
                null,
                Paint()
                  ..color = Color.fromRGBO(
                    0,
                    0,
                    0,
                    t < 0.6 ? 1 : (1 - t) / 0.4,
                  ),
              );
              painter.paint(
                canvas,
                Offset(-painter.width / 2, -painter.height / 2),
              );
              canvas.restore();
              canvas.restore();
            },
          ),
        ),
      ),
    );
  }
}

/// Vertical background gradient helper.
void paintBackground(Canvas canvas, Vector2 size, Color top, Color bottom) {
  final rect = Rect.fromLTWH(0, 0, size.x, size.y);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(rect),
  );
}
