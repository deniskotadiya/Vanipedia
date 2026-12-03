import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/audio_controller.dart';
import '../state/library_controller.dart';
import '../widgets/audio_sheet.dart';
import 'page_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final audio = context.watch<AudioController>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Library'),
          actions: [
            IconButton(
              tooltip: 'Clear history',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: lib.history.isEmpty ? null : lib.clearHistory,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Bookmarks'),
              Tab(text: 'History'),
              Tab(text: 'Audio'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _RefList(
              refs: lib.bookmarks,
              emptyText: 'No bookmarks yet.\nTap the bookmark icon while reading.',
              onDismissed: lib.toggleBookmark,
            ),
            _RefList(
              refs: lib.history,
              emptyText: 'Pages you read will appear here.',
            ),
            _AudioHistoryList(tracks: audio.recentTracks),
          ],
        ),
      ),
    );
  }
}

class _RefList extends StatelessWidget {
  const _RefList({
    required this.refs,
    required this.emptyText,
    this.onDismissed,
  });

  final List<WikiPageRef> refs;
  final String emptyText;
  final void Function(WikiPageRef ref)? onDismissed;

  @override
  Widget build(BuildContext context) {
    if (refs.isEmpty) {
      return Center(child: Text(emptyText, textAlign: TextAlign.center));
    }
    return ListView.builder(
      itemCount: refs.length,
      itemBuilder: (context, i) {
        final ref = refs[i];
        final tile = ListTile(
          leading: Icon(
            ref.isCategory ? Icons.folder_outlined : Icons.article_outlined,
          ),
          title: Text(ref.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: ref.site == WikiSite.vanipedia ? null : Text(ref.site.label),
          onTap: () => openWikiPage(context, ref),
        );
        if (onDismissed == null) return tile;
        return Dismissible(
          key: ValueKey('bm_${ref.encode()}'),
          background: Container(
            color: Theme.of(context).colorScheme.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline),
          ),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => onDismissed!(ref),
          child: tile,
        );
      },
    );
  }
}

class _AudioHistoryList extends StatelessWidget {
  const _AudioHistoryList({required this.tracks});

  final List<AudioTrack> tracks;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) {
      return const Center(
        child: Text(
          'Lectures and audio you play will appear here.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView.builder(
      itemCount: tracks.length,
      itemBuilder: (context, i) {
        final track = tracks[i];
        return ListTile(
          leading: const Icon(Icons.headphones),
          title: Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(track.site.label),
          onTap: () {
            context.read<AudioController>().playTrack(track, queue: tracks);
            AudioSheet.show(context);
          },
        );
      },
    );
  }
}
