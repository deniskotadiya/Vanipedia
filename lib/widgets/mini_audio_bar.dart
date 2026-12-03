import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/audio_controller.dart';
import 'audio_sheet.dart';

/// Docked mini-player bar displayed whenever an audio track is loaded.
class MiniAudioBar extends StatelessWidget {
  const MiniAudioBar({super.key, this.safeBottom = false});

  final bool safeBottom;

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioController>();
    final track = audio.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final totalMs = audio.duration.inMilliseconds;
    final progress = totalMs > 0
        ? (audio.position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : null;

    final content = InkWell(
      onTap: () => AudioSheet.show(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (audio.isBuffering)
            const LinearProgressIndicator(minHeight: 2.5)
          else if (progress != null)
            LinearProgressIndicator(value: progress, minHeight: 2.5)
          else
            const SizedBox(height: 2.5),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.graphic_eq,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        audio.error != null
                            ? 'Tap to retry'
                            : audio.isBuffering
                                ? 'Loading audio...'
                                : audio.duration > Duration.zero
                                    ? '${_fmt(audio.position)} / ${_fmt(audio.duration)}'
                                    : track.site.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: audio.error != null
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: audio.isPlaying ? 'Pause' : 'Play',
                  icon: Icon(audio.isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: audio.togglePlayPause,
                ),
                IconButton(
                  tooltip: 'Close player',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: audio.stop,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Material(
      color: theme.colorScheme.primaryContainer,
      elevation: 2,
      child: safeBottom ? SafeArea(top: false, child: content) : content,
    );
  }
}
