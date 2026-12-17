import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Store / developer details shown in Settings. Fill these in before upload.
class AppInfo {
  AppInfo._();

  static const appName = 'Fun Box: 4 in 1';

  /// Must match applicationId in android/app/build.gradle.kts.
  static const packageId = 'com.funbox.fourinone';

  // TODO: replace with your developer name and support email
  // (use the same email as your Play Console contact details).
  static const developerName = 'Fun Box Games';
  static const supportEmail = 'support@example.com';

  /// Public URL of PRIVACY_POLICY.md once hosted. While empty, the in-app
  /// policy page is shown without an "open online" link.
  static const privacyPolicyUrl =
      'https://aarushikhunt-code.github.io/funbox-4in1/privacy.html';

  static const lastUpdated = 'December 2026';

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

  static Future<bool> email({String subject = 'Fun Box feedback'}) => open(
    Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: 'subject=${Uri.encodeComponent(subject)}',
    ),
  );
}
