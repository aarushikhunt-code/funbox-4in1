import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence for best scores and settings. No data leaves the device.
class Prefs {
  Prefs._();

  static late SharedPreferences _p;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static int best(String gameId) => _p.getInt('best_$gameId') ?? 0;

  /// Stores [score] if it beats the current best. Returns true on a new record.
  static bool submit(String gameId, int score) {
    if (score > best(gameId)) {
      _p.setInt('best_$gameId', score);
      return true;
    }
    return false;
  }

  static bool get vibration => _p.getBool('vibration') ?? true;
  static set vibration(bool v) => _p.setBool('vibration', v);

  /// Show the "How to play" card the first time each game is opened.
  static bool get showTips => _p.getBool('show_tips') ?? true;
  static set showTips(bool v) => _p.setBool('show_tips', v);

  static bool tipSeen(String gameId) => _p.getBool('tip_$gameId') ?? false;
  static void markTipSeen(String gameId) => _p.setBool('tip_$gameId', true);

  static Future<void> resetScores() async {
    for (final k in _p.getKeys().where((k) => k.startsWith('best_')).toList()) {
      await _p.remove(k);
    }
  }

  static Future<void> resetTips() async {
    for (final k in _p.getKeys().where((k) => k.startsWith('tip_')).toList()) {
      await _p.remove(k);
    }
  }
}

/// Haptic feedback that respects the user's vibration setting.
class Haptics {
  Haptics._();

  static void light() {
    if (Prefs.vibration) HapticFeedback.lightImpact();
  }

  static void medium() {
    if (Prefs.vibration) HapticFeedback.mediumImpact();
  }

  static void heavy() {
    if (Prefs.vibration) HapticFeedback.heavyImpact();
  }

  static void select() {
    if (Prefs.vibration) HapticFeedback.selectionClick();
  }
}
