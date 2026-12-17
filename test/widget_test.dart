import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:fun_box/core/arcade_game.dart';
import 'package:fun_box/core/game_shell.dart';
import 'package:fun_box/core/prefs.dart';
import 'package:fun_box/games/blocks/block_puzzle_game.dart';
import 'package:fun_box/games/merge/fruit_merge_game.dart';
import 'package:fun_box/games/slice/fruit_slice_game.dart';
import 'package:fun_box/games/stack/stack_tower_game.dart';
import 'package:fun_box/main.dart';
import 'package:fun_box/menu/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads [create]d game the same way GameWidget does, at a phone-like size.
Future<T> _load<T extends ArcadeGame>(T Function() create) async {
  final game = await initializeGame(create);
  game.onGameResize(Vector2(400, 860));
  return game;
}

void _render(ArcadeGame game) {
  final recorder = PictureRecorder();
  game.render(Canvas(recorder));
  recorder.endRecording();
}

void _run(ArcadeGame game, int frames, [void Function(int frame)? each]) {
  for (var i = 0; i < frames; i++) {
    game.update(1 / 60);
    each?.call(i);
    if (i % 30 == 0) _render(game);
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  testWidgets('home screen lists all four games', (tester) async {
    await tester.pumpWidget(const FunBoxApp());
    await tester.pump();
    expect(find.text('Fruit Slash'), findsOneWidget);
    expect(find.text('Fruit Merge'), findsOneWidget);
    expect(find.text('Block Fit'), findsOneWidget);
    expect(find.text('Stack Up'), findsOneWidget);
  });

  testWidgets('game canvas fills the whole screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameShell(
          title: 'Block Fit',
          accent: const Color(0xFF4FACFE),
          create: BlockPuzzleGame.new,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      tester.getSize(find.byWidgetPredicate((w) => w is GameWidget)),
      screen,
    );
  });

  testWidgets('tutorial shows on first open only', (tester) async {
    Widget shell() => MaterialApp(
      home: GameShell(
        title: 'Stack Up',
        accent: const Color(0xFF43E97B),
        create: StackTowerGame.new,
      ),
    );
    await tester.pumpWidget(shell());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text("Got it, let's play!"), findsOneWidget);
    await tester.tap(find.text("Got it, let's play!"));
    await tester.pump();
    expect(find.text("Got it, let's play!"), findsNothing);
    expect(Prefs.tipSeen('stack'), isTrue);
  });

  testWidgets('settings, how-to-play and privacy pages open', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    expect(find.text('Vibration'), findsOneWidget);
    expect(find.text('Reset best scores'), findsOneWidget);

    await tester.tap(find.text('How to play'));
    await tester.pumpAndSettle();
    expect(find.text('Fruit Merge'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Privacy policy'), 200);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('Information we collect'), findsOneWidget);
  });

  test('reset scores clears every best score', () async {
    Prefs.submit('slice', 10);
    Prefs.submit('blocks', 20);
    await Prefs.resetScores();
    expect(Prefs.best('slice'), 0);
    expect(Prefs.best('blocks'), 0);
  });

  test('fruit slice: missed fruit costs lives until game over', () async {
    final g = await _load(FruitSliceGame.new);
    _run(g, 60 * 60);
    expect(g.lives.value, lessThan(3));
  });

  test('fruit merge: dropping fruit merges and scores', () async {
    final g = await _load(FruitMergeGame.new);
    _run(g, 3000, (i) {
      if (i % 35 == 0) g.dropAt(i % 70 == 0 ? 120 : 280);
    });
    expect(g.score.value, greaterThan(0));
  });

  test('block puzzle: starts with a playable tray', () async {
    final g = await _load(BlockPuzzleGame.new);
    _run(g, 120);
    expect(g.isOver, isFalse);
  });

  test('stack tower: random taps eventually miss, restart resets', () async {
    final g = await _load(StackTowerGame.new);
    var taps = 0;
    _run(g, 4000, (i) {
      if (!g.isOver && i % 47 == 0) {
        g.tap();
        taps++;
      }
    });
    expect(taps, greaterThan(1));
    expect(g.isOver, isTrue);
    g.restart();
    expect(g.score.value, 0);
    expect(g.isOver, isFalse);
  });
}
