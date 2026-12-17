import 'package:flutter/material.dart';

import '../core/app_info.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'Information we collect',
      'None. ${AppInfo.appName} does not collect, store, transmit or share any '
          'personal information.',
    ),
    (
      'Data saved on your device',
      'The app saves your best scores and settings (vibration, tutorials) '
          'locally on your device so they are there the next time you play. '
          'This data never leaves your device. You can delete it any time '
          'from Settings → Reset best scores, by clearing the app storage, or '
          'by uninstalling the app.',
    ),
    (
      'Internet, ads and analytics',
      'The games work fully offline. The app contains no ads, no analytics, '
          'no tracking and no third-party SDKs that collect data. The internet '
          'is only used if you choose to open a link (for example "Rate the '
          'app" or "Contact us"), which opens in another app.',
    ),
    (
      'Permissions',
      'The app does not ask for any special permissions. Vibration feedback '
          'uses the standard system haptics and can be turned off in Settings.',
    ),
    (
      'Children',
      'The app does not knowingly collect information from anyone, including '
          'children under 13.',
    ),
    (
      'Changes to this policy',
      'If this policy changes, the updated version will be included in an '
          'app update and published at the policy URL on our store listing.',
    ),
    ('Contact', 'Questions about this policy? Email ${AppInfo.supportEmail}.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14112A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Privacy Policy'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Last updated: ${AppInfo.lastUpdated}',
            style: const TextStyle(color: Colors.white54),
          ),
          const SizedBox(height: 16),
          for (final (title, body) in _sections) ...[
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (AppInfo.privacyPolicyUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () =>
                  AppInfo.open(Uri.parse(AppInfo.privacyPolicyUrl)),
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('View online version'),
            ),
        ],
      ),
    );
  }
}
