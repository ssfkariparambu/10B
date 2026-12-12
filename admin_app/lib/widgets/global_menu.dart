import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/app_data_service.dart';

class GlobalThreeDotMenu extends StatelessWidget {
  final bool showSortAndFilter;
  final VoidCallback? onOpenSort;
  final VoidCallback? onOpenFilter;

  const GlobalThreeDotMenu({
    super.key,
    this.showSortAndFilter = false,
    this.onOpenSort,
    this.onOpenFilter,
  });

  void _showThemeDialog(BuildContext context) {
    final current = ThemeController.instance.mode;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Select Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<AppThemeMode>(
              title: const Text('Default'),
              value: AppThemeMode.defaultTheme,
              groupValue: current,
              onChanged: (v) {
                if (v != null) ThemeController.instance.setMode(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile<AppThemeMode>(
              title: const Text('Light'),
              value: AppThemeMode.lightTheme,
              groupValue: current,
              onChanged: (v) {
                if (v != null) ThemeController.instance.setMode(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile<AppThemeMode>(
              title: const Text('Dark'),
              value: AppThemeMode.darkTheme,
              groupValue: current,
              onChanged: (v) {
                if (v != null) ThemeController.instance.setMode(v);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) async {
    final remoteConfig = await AppDataService.instance.fetchAppUpdateConfig();
    if (!context.mounted) return;
    const currentVersion = '2.0.0';
    final latestVersion = remoteConfig['latestVersion'] ?? currentVersion;
    final updateNote = remoteConfig['releaseNotes'] ?? 'You are using the latest version of 10B App.';
    final updateUrl = remoteConfig['apkUrl'] ?? '';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('About 10B'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Class 10B Batch Reunion Platform', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Current Version: $currentVersion'),
            Text('Latest Version: $latestVersion'),
            const SizedBox(height: 12),
            Text(updateNote, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            if (latestVersion != currentVersion && updateUrl.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  'New Update Available! Copy link to download APK:\n$updateUrl',
                  style: const TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (val) {
        if (val == 'sort' && onOpenSort != null) onOpenSort!();
        if (val == 'filter' && onOpenFilter != null) onOpenFilter!();
        if (val == 'theme') _showThemeDialog(context);
        if (val == 'about') _showAboutDialog(context);
      },
      itemBuilder: (_) => [
        if (showSortAndFilter) ...[
          const PopupMenuItem(
            value: 'sort',
            child: Row(
              children: [Icon(Icons.sort, size: 20), SizedBox(width: 10), Text('Sort')],
            ),
          ),
          const PopupMenuItem(
            value: 'filter',
            child: Row(
              children: [Icon(Icons.filter_list, size: 20), SizedBox(width: 10), Text('Filter')],
            ),
          ),
        ],
        const PopupMenuItem(
          value: 'theme',
          child: Row(
            children: [Icon(Icons.brightness_6_outlined, size: 20), SizedBox(width: 10), Text('Theme')],
          ),
        ),
        const PopupMenuItem(
          value: 'about',
          child: Row(
            children: [Icon(Icons.info_outline, size: 20), SizedBox(width: 10), Text('About')],
          ),
        ),
      ],
    );
  }
}
