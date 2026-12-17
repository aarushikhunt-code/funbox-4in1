import 'package:flutter/material.dart';

class GameGuide {
  const GameGuide({
    required this.id,
    required this.title,
    required this.color,
    required this.icon,
    required this.goal,
    required this.steps,
    required this.tip,
  });

  final String id;
  final String title;
  final Color color;
  final IconData icon;
  final String goal;
  final List<String> steps;
  final String tip;
}

const gameGuides = <GameGuide>[
  GameGuide(
    id: 'slice',
    title: 'Fruit Slash',
    color: Color(0xFFFF5F6D),
    icon: Icons.content_cut_rounded,
    goal: 'Slice as much flying fruit as you can.',
    steps: [
      'Swipe your finger across the screen to slice fruit.',
      'Each fruit you slice gives 1 point.',
      'Slice 3 or more fruits in one swipe for a combo bonus.',
      'Letting a fruit fall costs a heart. Lose 3 hearts and the game ends.',
      'Never slice a bomb: it ends the game at once!',
    ],
    tip: 'Wait for fruits to line up, then cut them all with one long swipe.',
  ),
  GameGuide(
    id: 'merge',
    title: 'Fruit Merge',
    color: Color(0xFFFFB347),
    icon: Icons.merge_rounded,
    goal: 'Merge fruits to grow the biggest watermelon.',
    steps: [
      'Drag left or right to aim, then release to drop the fruit.',
      'Two identical fruits that touch merge into a bigger fruit.',
      'Cherry → Strawberry → Grape → Lemon → Orange → Apple → Peach → Pear → Pineapple → Melon → Watermelon.',
      'Bigger merges give more points. Two watermelons merge for +100!',
      'If fruit stays above the red line for too long, the game ends.',
    ],
    tip: 'Keep big fruits on one side and small fruits on the other.',
  ),
  GameGuide(
    id: 'blocks',
    title: 'Block Fit',
    color: Color(0xFF4FACFE),
    icon: Icons.grid_view_rounded,
    goal: 'Place blocks and clear lines for as long as possible.',
    steps: [
      'Drag a piece from the tray onto the 8×8 board.',
      'Fill a whole row or column to clear it.',
      'Clearing several lines at once, or in a row, gives combo points.',
      'You get 3 new pieces after placing all three.',
      'The game ends when no piece fits on the board.',
    ],
    tip: 'Keep space free for the big 3×3 square and the long 5-block line.',
  ),
  GameGuide(
    id: 'stack',
    title: 'Stack Up',
    color: Color(0xFF43E97B),
    icon: Icons.layers_rounded,
    goal: 'Build the tallest tower you can.',
    steps: [
      'A block slides from side to side. Tap anywhere to drop it.',
      'The part hanging over the edge is cut off, so the next block is smaller.',
      'Land exactly on top for a PERFECT drop: no cut and a bonus point.',
      '3 perfect drops in a row make the block grow wider again.',
      'Miss the tower completely and the game ends.',
    ],
    tip: 'Watch the block\'s edge, not its centre, when you tap.',
  ),
];

GameGuide guideFor(String id) => gameGuides.firstWhere((g) => g.id == id);

/// Full guide card. Used in the How to Play screen and as the first-time
/// tutorial inside each game.
class GuideCard extends StatelessWidget {
  const GuideCard({super.key, required this.guide, this.compact = false});

  final GameGuide guide;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: guide.color,
              foregroundColor: Colors.white,
              child: Icon(guide.icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                guide.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          guide.goal,
          style: TextStyle(
            color: guide.color,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < guide.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 10, top: 1),
                  decoration: BoxDecoration(
                    color: guide.color.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    guide.steps[i],
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (!compact) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: Color(0xFFFFD54F),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    guide.tip,
                    style: const TextStyle(color: Colors.white, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14112A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('How to Play'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: gameGuides.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1B2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: gameGuides[i].color.withValues(alpha: 0.4),
            ),
          ),
          child: GuideCard(guide: gameGuides[i]),
        ),
      ),
    );
  }
}
