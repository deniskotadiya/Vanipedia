import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config.dart';
import '../core/launch.dart';
import '../services/wiki_api.dart';
import '../state/settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/vanipedia_lotus.png',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.spa,
                          size: 40,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vanipedia Reader',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Teachings & lectures of Śrīla Prabhupāda',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const _Header('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final c in AppThemeChoice.values)
                  ChoiceChip(
                    label: Text(switch (c) {
                      AppThemeChoice.system => 'System',
                      AppThemeChoice.light => 'Light',
                      AppThemeChoice.dark => 'Dark',
                      AppThemeChoice.sepia => 'Sepia',
                    }),
                    selected: s.choice == c,
                    onSelected: (_) => s.setChoice(c),
                  ),
              ],
            ),
          ),
          const _Header('Reading size'),
          Slider(
            value: s.fontScale,
            min: 0.8,
            max: 1.8,
            divisions: 10,
            label: '${(s.fontScale * 100).round()}%',
            onChanged: s.setFontScale,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Kṛṣṇa consciousness is the essence of Vedic knowledge.',
              style: TextStyle(fontSize: 16 * s.fontScale, height: 1.5),
            ),
          ),
          const _Header('Offline'),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Clear offline page cache'),
            subtitle: const Text('Pages you read are saved for offline use.'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await context.read<WikiApi>().clearCache();
              messenger.showSnackBar(
                const SnackBar(content: Text('Offline cache cleared')),
              );
            },
          ),
          const _Header('Vanipedia'),
          ListTile(
            leading: const Icon(Icons.public),
            title: const Text('Open vanipedia.org'),
            onTap: () => openExternal(AppConfig.siteBase),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined),
            title: const Text('Donate'),
            onTap: () => openExternal(AppConfig.donateUrl),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact'),
            onTap: () => openExternal(AppConfig.contactUrl),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Unofficial reader app. All content belongs to Vanipedia / Vanimedia '
              'and the original copyright holders.',
              style: theme.textTheme.bodySmall,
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
