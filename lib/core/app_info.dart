import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// App details used in Settings ("About", "Rate the app").
class AppInfo {
  AppInfo._();

  static const appName = 'Fun Box: 4 in 1';

  /// Must match applicationId in android/app/build.gradle.kts.
  static const packageId = 'com.funbox.fourinone';

  static Uri get playStoreUri =>
      Uri.parse('https://play.google.com/store/apps/details?id=$packageId');
  static Uri get marketUri => Uri.parse('market://details?id=$packageId');

  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open $uri: $e');
      return false;
    }
  }

  static Future<bool> rate() async =>
      await open(marketUri) || await open(playStoreUri);
}
