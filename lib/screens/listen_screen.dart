import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sections.dart';
import '../models/models.dart';
import '../services/wiki_api.dart';
import '../state/audio_controller.dart';
import '../widgets/audio_sheet.dart';
import 'page_screen.dart';

class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});

  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  Future<List<AudioTrack>>? _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<WikiApi>().fetchAudioLibrary();
  }

  Future<void> _refresh() async {
    final next = context.read<WikiApi>().fetchAudioLibrary();
    setState(() => _future = next);
    await next;
  }

  void _play(AudioTrack track, List<AudioTrack> queue) {
    context.read<AudioController>().playTrack(track, queue: queue);
    AudioSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audio = context.watch<AudioController>();
    final recent = audio.recentTracks;

    return Scaffold(
      appBar: AppBar(title: const Text('Listen to Lectures')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'Explore Śrīla Prabhupāda’s recorded lectures, morning walks, conversations, and devotional audio.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text('Collections', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 2.6,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final item in kListenTopics)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => openWikiPage(
                        context,
                        item.ref,
                        fallbackSearch: item.fallbackSearch,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Icon(item.icon, color: theme.colorScheme.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Recently Played', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < recent.take(5).length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          audio.currentTrack?.id == recent[i].id && audio.isPlaying
                              ? Icons.graphic_eq
                              : Icons.play_circle_outline,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(
                          recent[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(recent[i].site.label),
                        onTap: () => _play(recent[i], recent),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Featured Audio', style: theme.textTheme.titleMedium),
                IconButton(
                  tooltip: 'Refresh audio',
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _refresh,
                ),
              ],
            ),
            const SizedBox(height: 4),
            FutureBuilder<List<AudioTrack>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('Could not load featured audio right now.'),
                          const SizedBox(height: 8),
                          FilledButton.tonal(
                            onPressed: _refresh,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final tracks = snap.data ?? const [];
                if (tracks.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text(
                            'Tap "Audio Recordings" or "Vanimedia Audio" above to browse lecture audio pages.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonal(
                            onPressed: () => openWikiPage(
                              context,
                              const WikiPageRef(
                                WikiSite.vanipedia,
                                "Śrīla Prabhupāda's Audio Recordings",
                              ),
                            ),
                            child: const Text('Browse Audio Recordings'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < tracks.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Icon(
                              audio.currentTrack?.id == tracks[i].id &&
                                      audio.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            tracks[i].title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(tracks[i].site.label),
                          onTap: () => _play(tracks[i], tracks),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
