import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../menu/how_to_play.dart';
import 'arcade_game.dart';
import 'prefs.dart';

/// Hosts one [ArcadeGame] with a Flutter HUD on top: back, score, best,
/// lives, pause, and the game-over panel.
class GameShell extends StatefulWidget {
  const GameShell({
    super.key,
    required this.title,
    required this.accent,
    required this.create,
  });

  final String title;
  final Color accent;
  final ArcadeGame Function() create;

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  late final ArcadeGame game = widget.create();
  bool _paused = false;
  bool _newBest = false;
  bool _tutorial = false;
  int _best = 0;

  @override
  void initState() {
    super.initState();
    _best = Prefs.best(game.gameId);
    game.over.addListener(_onOver);
    if (Prefs.showTips && !Prefs.tipSeen(game.gameId)) {
      _tutorial = true;
      game.pauseEngine();
    }
  }

  void _openTutorial() => setState(() => _tutorial = true);

  void _closeTutorial() {
    Prefs.markTipSeen(game.gameId);
    setState(() => _tutorial = false);
    // Opened from the pause menu: stay paused. First launch: start playing.
    if (!_paused) game.resumeEngine();
  }

  @override
  void dispose() {
    game.over.removeListener(_onOver);
    super.dispose();
  }

  void _onOver() {
    if (!game.over.value) return;
    final isNew = Prefs.submit(game.gameId, game.score.value);
    setState(() {
      _newBest = isNew;
      _best = Prefs.best(game.gameId);
    });
  }

  void _togglePause() {
    if (game.isOver || _tutorial) return;
    setState(() => _paused = !_paused);
    _paused ? game.pauseEngine() : game.resumeEngine();
  }

  void _restart() {
    setState(() {
      _paused = false;
      _newBest = false;
    });
    game.restart();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    game.hudHeight = pad.top + 64;
    game.bottomInset = pad.bottom;

    return PopScope(
      canPop: _paused || game.isOver,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _tutorial ? _closeTutorial() : _togglePause();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: GameWidget(game: game)),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: SizedBox(height: 64, child: _topBar(context)),
              ),
            ),
            Positioned(
              top: pad.top + 70,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: ValueListenableBuilder<String?>(
                  valueListenable: game.banner,
                  builder: (_, text, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: text == null
                        ? const SizedBox.shrink()
                        : Center(
                            key: ValueKey(text),
                            child: _Pill(text: text, color: widget.accent),
                          ),
                  ),
                ),
              ),
            ),
            if (_paused && !_tutorial) _pauseOverlay(),
            ValueListenableBuilder<bool>(
              valueListenable: game.over,
              builder: (_, isOver, _) =>
                  isOver ? _gameOverOverlay() : const SizedBox.shrink(),
            ),
            if (_tutorial) _tutorialOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: game.score,
                  builder: (_, s, _) => Text(
                    '$s',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black45)],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'BEST $_best',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black45)],
                  ),
                ),
              ],
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: game.lives,
            builder: (_, lives, _) {
              if (lives < 0) return const SizedBox.shrink();
              return Row(
                children: List.generate(
                  3,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      i < lives
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: i < lives
                          ? const Color(0xFFFF5370)
                          : Colors.white38,
                      size: 26,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          _RoundButton(icon: Icons.pause_rounded, onTap: _togglePause),
        ],
      ),
    );
  }

  Widget _tutorialOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1B2E),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: widget.accent.withValues(alpha: 0.6),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: GuideCard(guide: guideFor(game.gameId)),
                ),
              ),
              const SizedBox(height: 16),
              _BigButton(
                label: _paused ? 'Back' : "Got it, let's play!",
                icon: _paused
                    ? Icons.arrow_back_rounded
                    : Icons.play_arrow_rounded,
                color: widget.accent,
                onTap: _closeTutorial,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pauseOverlay() {
    return _Dialog(
      title: 'Paused',
      accent: widget.accent,
      children: [
        _BigButton(
          label: 'Resume',
          icon: Icons.play_arrow_rounded,
          color: widget.accent,
          onTap: _togglePause,
        ),
        const SizedBox(height: 12),
        _BigButton(
          label: 'Restart',
          icon: Icons.refresh_rounded,
          color: Colors.white24,
          onTap: _restart,
        ),
        const SizedBox(height: 12),
        _BigButton(
          label: 'How to play',
          icon: Icons.menu_book_rounded,
          color: Colors.white24,
          onTap: _openTutorial,
        ),
        const SizedBox(height: 12),
        _BigButton(
          label: 'Home',
          icon: Icons.home_rounded,
          color: Colors.white24,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _gameOverOverlay() {
    return _Dialog(
      title: 'Game Over',
      accent: widget.accent,
      children: [
        if (_newBest)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD54F),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'NEW BEST!',
              style: TextStyle(
                color: Color(0xFF3E2A00),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ),
        Text(
          '${game.score.value}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 64,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          'Best: $_best',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 24),
        _BigButton(
          label: 'Play Again',
          icon: Icons.refresh_rounded,
          color: widget.accent,
          onTap: _restart,
        ),
        const SizedBox(height: 12),
        _BigButton(
          label: 'Home',
          icon: Icons.home_rounded,
          color: Colors.white24,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _Dialog extends StatelessWidget {
  const _Dialog({
    required this.title,
    required this.accent,
    required this.children,
  });

  final String title;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          builder: (_, s, child) => Transform.scale(scale: s, child: child),
          child: Container(
            width: 300,
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2E),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: accent.withValues(alpha: 0.6),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 30,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        onPressed: () {
          Haptics.select();
          onTap();
        },
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black26,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black38)],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
