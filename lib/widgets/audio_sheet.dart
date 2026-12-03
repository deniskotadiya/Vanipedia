import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/page_screen.dart';
import '../state/audio_controller.dart';

/// Full modal bottom-sheet audio player backed by [AudioController].
class AudioSheet extends StatelessWidget {
  const AudioSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const AudioSheet(),
    );
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioController>();
    final track = audio.currentTrack;
    final theme = Theme.of(context);

    if (track == null) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No lecture audio is currently selected.'),
        ),
      );
    }

    final totalMs = audio.duration.inMilliseconds;
    final max = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final sliderVal =
        audio.position.inMilliseconds.toDouble().clamp(0.0, max).toDouble();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.headphones,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          track.site.label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (track.sourcePage != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      final ref = track.sourcePage!;
                      Navigator.of(context).pop();
                      openWikiPage(context, ref);
                    },
                    icon: const Icon(Icons.article_outlined, size: 18),
                    label: Text('Open "${track.sourcePage!.title}"'),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (audio.error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          audio.error!,
                          style: TextStyle(color: theme.colorScheme.onErrorContainer),
                        ),
                      ),
                      TextButton(
                        onPressed: audio.togglePlayPause,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Slider(
                value: sliderVal,
                max: max,
                onChanged: totalMs > 0
                    ? (v) => audio.seek(Duration(milliseconds: v.round()))
                    : null,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_fmt(audio.position), style: theme.textTheme.bodySmall),
                  Text(_fmt(audio.duration), style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              if (audio.isBuffering)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Previous',
                      iconSize: 30,
                      icon: const Icon(Icons.skip_previous),
                      onPressed: audio.hasPrevious || audio.position.inSeconds > 5
                          ? audio.skipPrevious
                          : null,
                    ),
                    IconButton(
                      tooltip: 'Back 10 seconds',
                      iconSize: 34,
                      icon: const Icon(Icons.replay_10),
                      onPressed: () =>
                          audio.seek(audio.position - const Duration(seconds: 10)),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filled(
                      tooltip: audio.isPlaying ? 'Pause' : 'Play',
                      iconSize: 40,
                      icon: Icon(audio.isPlaying ? Icons.pause : Icons.play_arrow),
                      onPressed: audio.togglePlayPause,
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Forward 10 seconds',
                      iconSize: 34,
                      icon: const Icon(Icons.forward_10),
                      onPressed: () =>
                          audio.seek(audio.position + const Duration(seconds: 10)),
                    ),
                    IconButton(
                      tooltip: 'Next',
                      iconSize: 30,
                      icon: const Icon(Icons.skip_next),
                      onPressed: audio.hasNext ? audio.skipNext : null,
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Speed: ', style: theme.textTheme.labelMedium),
                  const SizedBox(width: 4),
                  for (final sp in AudioController.supportedSpeeds)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text('${sp}x'),
                        selected: audio.speed == sp,
                        onSelected: (_) => audio.setSpeed(sp),
                      ),
                    ),
                ],
              ),
              if (audio.queue.length > 1) ...[
                const SizedBox(height: 16),
                Text(
                  'Queue (${audio.currentIndex + 1}/${audio.queue.length})',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: audio.queue.length,
                    itemBuilder: (context, i) {
                      final item = audio.queue[i];
                      final active = i == audio.currentIndex;
                      return ListTile(
                        dense: true,
                        selected: active,
                        leading: Icon(
                          active ? Icons.volume_up : Icons.music_note_outlined,
                          size: 20,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => audio.playTrack(item, queue: audio.queue),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
