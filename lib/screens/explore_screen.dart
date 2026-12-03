import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/launch.dart';
import '../core/sections.dart';
import '../state/audio_controller.dart';
import '../state/library_controller.dart';
import '../widgets/audio_sheet.dart';
import 'page_screen.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lastRead = context.watch<LibraryController>().history.firstOrNull;
    final audio = context.watch<AudioController>();
    final lastAudio = audio.currentTrack ?? audio.recentTracks.firstOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vanipedia'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _LotusHeroCard(theme: theme),
          if (lastAudio != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: ListTile(
                leading: Icon(
                  audio.isPlaying ? Icons.graphic_eq : Icons.headphones,
                  color: theme.colorScheme.secondary,
                ),
                title: const Text('Continue listening'),
                subtitle: Text(
                  lastAudio.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.play_arrow),
                onTap: () {
                  if (audio.currentTrack?.id == lastAudio.id) {
                    AudioSheet.show(context);
                  } else {
                    audio.playTrack(lastAudio, queue: audio.recentTracks);
                    AudioSheet.show(context);
                  }
                },
              ),
            ),
          ],
          if (lastRead != null) ...[
            const SizedBox(height: 10),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: ListTile(
                leading: Icon(Icons.history, color: theme.colorScheme.primary),
                title: const Text('Continue reading'),
                subtitle: Text(
                  '${lastRead.title} • ${lastRead.site.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openWikiPage(context, lastRead),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(
              'Know About God & Kṛṣṇa',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.55,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final topic in kGodTopics) _DiscoveryCard(topic: topic),
            ],
          ),
          for (final group in kSectionGroups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 8),
              child: Text(
                group.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 2.6,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final link in group.items) _SectionCard(link: link),
              ],
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 8),
            child: Text(
              'Sister Portals (In-App)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < kSisterPortals.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      kSisterPortals[i].icon,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(kSisterPortals[i].label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openWikiPage(context, kSisterPortals[i].ref),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(
              'Community',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final link in kExternalLinks)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(link.icon),
              title: Text(link.label),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => openExternal(link.url),
            ),
        ],
      ),
    );
  }
}

class _LotusHeroCard extends StatelessWidget {
  const _LotusHeroCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/vanipedia_lotus.png',
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 56,
                height: 56,
                color: theme.colorScheme.primary,
                child: const Icon(Icons.spa, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The Essence of Vedic Knowledge',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Explore teachings, listen to lectures, and learn about God.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({required this.topic});

  final DiscoveryTopic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openWikiPage(
          context,
          topic.target,
          fallbackSearch: topic.fallbackSearch,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(topic.icon, color: theme.colorScheme.primary, size: 22),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topic.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.link});

  final SectionLink link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openWikiPage(
          context,
          link.ref,
          fallbackSearch: link.fallbackSearch,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(link.icon, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  link.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
