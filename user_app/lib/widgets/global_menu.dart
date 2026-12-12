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
            RadioListTile(
              title: const Text('Default'),
              value: AppThemeMode.defaultTheme,
              groupValue: current,
              onChanged: (v) {
                if (v != null) ThemeController.instance.setMode(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile(
              title: const Text('Light'),
              value: AppThemeMode.lightTheme,
              groupValue: current,
              onChanged: (v) {
                if (v != null) ThemeController.instance.setMode(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile(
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

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeController.instance.isDark;
    final iconColor = isDark ? Colors.white : Colors.black87;
    final textColor = isDark ? Colors.white : Colors.black87;

    return PopupMenuButton(
      icon: const Icon(Icons.more_vert, color: Colors.white),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      onSelected: (val) {
        if (val == 'sort' && onOpenSort != null) onOpenSort!();
        if (val == 'filter' && onOpenFilter != null) onOpenFilter!();
        if (val == 'theme') _showThemeDialog(context);
        if (val == 'about') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AboutFullScreenPage()),
          );
        }
      },
      itemBuilder: (_) => [
        if (showSortAndFilter) ...[
          PopupMenuItem(
            value: 'sort',
            child: Row(
              children: [
                Icon(Icons.sort, size: 20, color: iconColor),
                const SizedBox(width: 10),
                Text('Sort', style: TextStyle(color: textColor)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'filter',
            child: Row(
              children: [
                Icon(Icons.filter_list, size: 20, color: iconColor),
                const SizedBox(width: 10),
                Text('Filter', style: TextStyle(color: textColor)),
              ],
            ),
          ),
        ],
        PopupMenuItem(
          value: 'theme',
          child: Row(
            children: [
              Icon(Icons.brightness_6_outlined, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Text('Theme', style: TextStyle(color: textColor)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'about',
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Text('About', style: TextStyle(color: textColor)),
            ],
          ),
        ),
      ],
    );
  }
}

class AboutFullScreenPage extends StatelessWidget {
  const AboutFullScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    const currentVersion = '2.0.0';

    return Scaffold(
      appBar: AppBar(
        title:
            const Text('About', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder(
        future: AppDataService.instance.fetchAppUpdateConfig(),
        builder: (context, snapshot) {
          final config = (snapshot.data as Map?) ?? {};
          final latestVersion =
              config['latestVersion']?.toString() ?? currentVersion;
          final releaseNotes = config['releaseNotes']?.toString() ??
              'You are using the latest version of 10B Batch.';
          final apkUrl = config['apkUrl']?.toString() ?? '';
          final hasUpdate =
              latestVersion != currentVersion && apkUrl.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              const SizedBox(height: 16),
              Center(
                child: CircleAvatar(
                  radius: 46,
                  backgroundColor: theme.primary.withOpacity(0.15),
                  child: Text(
                    '10B',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  '10B Batch',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'Official Class 10B Community Platform',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ),
              const SizedBox(height: 28),
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('App Version & Updates',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.verified_outlined),
                        title: const Text('Installed Version'),
                        trailing: Text(currentVersion,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.cloud_sync_outlined),
                        title: const Text('Latest Available Version'),
                        trailing: Text(latestVersion,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 8),
                      Text(releaseNotes,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13.5, height: 1.4)),
                      if (hasUpdate) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'New Update Available! Copy link below to download APK:',
                                style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              SelectableText(
                                apkUrl,
                                style: const TextStyle(
                                    color: Colors.blue, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
