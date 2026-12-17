import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/app_info.dart';
import '../core/prefs.dart';
import 'how_to_play.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform()
        .then((info) {
          if (mounted) {
            setState(() => _version = '${info.version} (${info.buildNumber})');
          }
        })
        .catchError((_) {});
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset best scores?'),
        content: const Text(
          'This deletes the best score of all 4 games. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53950),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Prefs.resetScores();
      Haptics.medium();
      _snack('Best scores were reset');
    }
  }

  Future<void> _rate() async {
    if (!await AppInfo.rate()) _snack('Could not open the Play Store');
  }

  Future<void> _contact() async {
    if (!await AppInfo.email()) {
      _snack('No email app found. Write to ${AppInfo.supportEmail}');
    }
  }

  void _about() {
    showAboutDialog(
      context: context,
      applicationName: AppInfo.appName,
      applicationVersion: _version,
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset('assets/icon/icon.png', width: 56, height: 56),
      ),
      applicationLegalese: '© 2026 ${AppInfo.developerName}',
      children: const [
        SizedBox(height: 16),
        Text(
          'Four casual games in one app: Fruit Slash, Fruit Merge, Block Fit '
          'and Stack Up. Works offline, no ads, no data collection.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14112A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const _Header('Game'),
          _Group(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.vibration_rounded),
                title: const Text('Vibration'),
                subtitle: const Text('Haptic feedback while playing'),
                value: Prefs.vibration,
                onChanged: (v) {
                  setState(() => Prefs.vibration = v);
                  Haptics.select();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.school_rounded),
                title: const Text('Show tutorials'),
                subtitle: const Text(
                  'How-to-play card when a game opens first',
                ),
                value: Prefs.showTips,
                onChanged: (v) async {
                  setState(() => Prefs.showTips = v);
                  if (v) await Prefs.resetTips();
                },
              ),
            ],
          ),
          const _Header('Help'),
          _Group(
            children: [
              _Tile(
                icon: Icons.menu_book_rounded,
                title: 'How to play',
                subtitle: 'Rules and tips for all 4 games',
                onTap: () => _push(const HowToPlayScreen()),
              ),
              _Tile(
                icon: Icons.mail_rounded,
                title: 'Contact us',
                subtitle: AppInfo.supportEmail,
                onTap: _contact,
              ),
              _Tile(
                icon: Icons.star_rounded,
                title: 'Rate the app',
                subtitle: 'Enjoying Fun Box? Leave a review',
                onTap: _rate,
              ),
            ],
          ),
          const _Header('Data'),
          _Group(
            children: [
              _Tile(
                icon: Icons.delete_sweep_rounded,
                title: 'Reset best scores',
                subtitle: 'Scores are stored only on this device',
                color: const Color(0xFFFF6B7A),
                onTap: _confirmReset,
              ),
            ],
          ),
          const _Header('About'),
          _Group(
            children: [
              _Tile(
                icon: Icons.privacy_tip_rounded,
                title: 'Privacy policy',
                subtitle: 'No data is collected',
                onTap: () => _push(const PrivacyPolicyScreen()),
              ),
              _Tile(
                icon: Icons.info_rounded,
                title: 'About ${AppInfo.appName}',
                subtitle: _version.isEmpty ? null : 'Version $_version',
                onTap: _about,
              ),
              _Tile(
                icon: Icons.description_rounded,
                title: 'Open-source licenses',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppInfo.appName,
                  applicationVersion: _version,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppInfo.appName}${_version.isEmpty ? '' : '  •  v$_version'}\n'
              'Made with Flutter & Flame',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFFB39DFF),
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
      ),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF1E1B2E),
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, indent: 56, color: Colors.white10),
          children[i],
        ],
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: color),
    title: Text(title, style: TextStyle(color: color)),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
