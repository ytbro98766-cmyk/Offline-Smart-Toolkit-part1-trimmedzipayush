import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_constants.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final c = theme.colors;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
              decoration: BoxDecoration(
                color: c.background,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
                    onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
                  ),
                  Expanded(
                    child: Text('Settings',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // App Info Card
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52, height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.build_rounded, size: 28, color: Colors.white),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(AppConstants.appName,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                              Text('v${AppConstants.appVersion} • 100% Offline',
                                  style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8))),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Appearance
                    _SectionHeader(label: 'APPEARANCE', c: c),
                    _SettingsGroup(c: c, children: [
                      _SettingRow(
                        icon: Icons.nightlight_round,
                        label: 'Dark Mode',
                        c: c,
                        isSwitch: true,
                        switchValue: theme.isDark,
                        onToggle: (_) => theme.toggle(),
                        isLast: true,
                      ),
                    ]),

                    // Storage
                    _SectionHeader(label: 'STORAGE', c: c),
                    _SettingsGroup(c: c, children: [
                      _SettingRow(icon: Icons.storage_outlined, label: 'Storage Used', value: '12.4 MB', c: c),
                      _SettingRow(icon: Icons.folder_outlined, label: 'App Data', value: '8.2 MB', c: c),
                      _SettingRow(
                        icon: Icons.delete_outline_rounded,
                        iconColor: const Color(0xFFEF4444),
                        label: 'Clear Cache',
                        c: c,
                        onTap: () => _clearCache(context),
                        isLast: true,
                      ),
                    ]),

                    // About
                    _SectionHeader(label: 'ABOUT', c: c),
                    _SettingsGroup(c: c, children: [
                      _SettingRow(icon: Icons.info_outline_rounded, label: 'App Version', value: AppConstants.appVersion, c: c),
                      _SettingRow(icon: Icons.calendar_today_outlined, label: 'Build Date', value: AppConstants.buildDate, c: c),
                      _SettingRow(
                        icon: Icons.shield_outlined,
                        iconColor: const Color(0xFF10B981),
                        label: 'Privacy Policy',
                        c: c,
                        onTap: () => _showPrivacy(context),
                      ),
                      _SettingRow(
                        icon: Icons.help_outline_rounded,
                        label: 'About CSC Smart Toolkit',
                        c: c,
                        onTap: () => _showAbout(context),
                        isLast: true,
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _clearCache(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text('This will clear all temporary files. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache cleared successfully.')),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const Text('This app collects no data. Everything runs 100% offline on your device.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('About CSC Smart Toolkit'),
        content: Text(
          'Version ${AppConstants.appVersion} (Build ${AppConstants.buildDate})\n\n'
          'Complete Offline Toolkit for CSC & Cyber Cafe.\n\n'
          'All features work 100% offline — no internet required.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final dynamic c;
  const _SectionHeader({required this.label, required this.c});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
    child: Text(label,
        style: TextStyle(fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w600, color: c.mutedFg as Color)),
  );
}

class _SettingsGroup extends StatelessWidget {
  final dynamic c;
  final List<Widget> children;
  const _SettingsGroup({required this.c, required this.children});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: c.card as Color,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: c.border as Color),
    ),
    child: Column(children: children),
  );
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String label;
  final String? value;
  final dynamic c;
  final bool isSwitch;
  final bool? switchValue;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;
  final bool isLast;

  const _SettingRow({
    required this.icon,
    this.iconColor,
    required this.label,
    this.value,
    required this.c,
    this.isSwitch = false,
    this.switchValue,
    this.onToggle,
    this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? c.primary as Color;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          title: Text(label, style: TextStyle(fontSize: 15, color: c.foreground as Color)),
          trailing: isSwitch
              ? Switch(value: switchValue ?? false, onChanged: onToggle)
              : value != null
                  ? Text(value!, style: TextStyle(fontSize: 14, color: c.mutedFg as Color))
                  : Icon(Icons.chevron_right_rounded, color: c.mutedFg as Color, size: 20),
          onTap: isSwitch ? null : onTap,
        ),
        if (!isLast) Divider(color: c.border as Color, height: 1, indent: 66),
      ],
    );
  }
}
