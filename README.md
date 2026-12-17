# Fun Box: 4 in 1

A Flutter + Flame casual game collection with four games. All graphics are drawn in code, so the app ships with no image assets.

| Game | File | Controls |
|---|---|---|
| Fruit Slash: slice flying fruit, avoid bombs, 3 lives | `lib/games/slice/fruit_slice_game.dart` | Swipe |
| Fruit Merge: drop fruit, equal fruits merge (11 tiers) | `lib/games/merge/fruit_merge_game.dart` | Drag to aim, release to drop |
| Block Fit: 8×8 board, clear rows and columns | `lib/games/blocks/block_puzzle_game.dart` | Drag pieces |
| Stack Up: timing tower stacker | `lib/games/stack/stack_tower_game.dart` | Tap |

Shared code:
- `lib/core/arcade_game.dart`: base `FlameGame` (score, lives, game over, particles, pop text)
- `lib/core/game_shell.dart`: Flutter HUD, pause, game-over dialog, best score
- `lib/core/fruit_art.dart`: procedural fruit, half-fruit and bomb drawing
- `lib/core/prefs.dart`: local best scores and vibration setting

## Run

```
flutter pub get
flutter run
flutter test
```

To add a fifth game, subclass `ArcadeGame` and add an entry to `_entries` in `lib/menu/home_screen.dart`.

Publishing steps: see [PLAY_STORE.md](PLAY_STORE.md).
