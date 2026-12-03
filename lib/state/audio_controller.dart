import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/wiki_api.dart';

/// Abstraction over `just_audio.AudioPlayer` so AudioController is unit-testable.
abstract interface class AudioPlayerAdapter {
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<void> get completedStream;

  Future<void> setUrl(String url);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> stop();
  Future<void> dispose();
}

class _JustAudioAdapter implements AudioPlayerAdapter {
  AudioPlayer? _player;
  final _posCtrl = StreamController<Duration>.broadcast();
  final _durCtrl = StreamController<Duration?>.broadcast();
  final _playCtrl = StreamController<bool>.broadcast();
  final _bufCtrl = StreamController<bool>.broadcast();
  final _doneCtrl = StreamController<void>.broadcast();
  final List<StreamSubscription<dynamic>> _subs = [];

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final p = AudioPlayer();
    _player = p;
    _subs.add(p.positionStream.listen(_posCtrl.add, onError: (Object _) {}));
    _subs.add(p.durationStream.listen(_durCtrl.add, onError: (Object _) {}));
    _subs.add(p.playerStateStream.listen(
      (state) {
        _playCtrl.add(state.playing);
        _bufCtrl.add(
          state.processingState == ProcessingState.loading ||
              state.processingState == ProcessingState.buffering,
        );
        if (state.processingState == ProcessingState.completed) {
          _doneCtrl.add(null);
        }
      },
      onError: (Object _) {},
    ));
    return p;
  }

  @override
  Stream<Duration> get positionStream => _posCtrl.stream;

  @override
  Stream<Duration?> get durationStream => _durCtrl.stream;

  @override
  Stream<bool> get playingStream => _playCtrl.stream;

  @override
  Stream<bool> get bufferingStream => _bufCtrl.stream;

  @override
  Stream<void> get completedStream => _doneCtrl.stream;

  @override
  Future<void> setUrl(String url) => _ensurePlayer().setUrl(url);

  @override
  Future<void> play() => _ensurePlayer().play();

  @override
  Future<void> pause() => _ensurePlayer().pause();

  @override
  Future<void> seek(Duration position) => _ensurePlayer().seek(position);

  @override
  Future<void> setSpeed(double speed) => _ensurePlayer().setSpeed(speed);

  @override
  Future<void> stop() => _player?.stop() ?? Future.value();

  @override
  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _player?.dispose();
    await _posCtrl.close();
    await _durCtrl.close();
    await _playCtrl.close();
    await _bufCtrl.close();
    await _doneCtrl.close();
  }
}

/// Persistent app-wide lecture & audio player with queue and recent tracks.
class AudioController extends ChangeNotifier {
  AudioController(
    this._prefs,
    this._api, {
    AudioPlayerAdapter? player,
  }) : _player = player ?? _JustAudioAdapter() {
    _loadRecent();
    _subs.add(_player.positionStream.listen(
      (d) {
        _position = d;
        _notify();
      },
      onError: (Object _) {},
    ));
    _subs.add(_player.durationStream.listen(
      (d) {
        _duration = d ?? Duration.zero;
        _notify();
      },
      onError: (Object _) {},
    ));
    _subs.add(_player.playingStream.listen(
      (p) {
        _isPlaying = p;
        _notify();
      },
      onError: (Object _) {},
    ));
    _subs.add(_player.bufferingStream.listen(
      (b) {
        _isBuffering = b;
        _notify();
      },
      onError: (Object _) {},
    ));
    _subs.add(_player.completedStream.listen(
      (_) {
        unawaited(_onTrackCompleted());
      },
      onError: (Object _) {},
    ));
  }

  static const _kRecentAudio = 'recent_audio_tracks';
  static const _maxRecent = 25;
  static const supportedSpeeds = <double>[0.85, 1.0, 1.25, 1.5];

  final SharedPreferences _prefs;
  final WikiApi _api;
  final AudioPlayerAdapter _player;
  final List<StreamSubscription<dynamic>> _subs = [];

  AudioTrack? _currentTrack;
  List<AudioTrack> _queue = const [];
  int _currentIndex = -1;
  List<AudioTrack> _recentTracks = [];
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isBuffering = false;
  String? _error;
  int _loadId = 0;
  bool _disposed = false;

  AudioTrack? get currentTrack => _currentTrack;
  List<AudioTrack> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  List<AudioTrack> get recentTracks => List.unmodifiable(_recentTracks);
  double get speed => _speed;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  String? get error => _error;
  bool get hasNext => _currentIndex >= 0 && _currentIndex + 1 < _queue.length;
  bool get hasPrevious => _currentIndex > 0 && _queue.isNotEmpty;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _onTrackCompleted() async {
    if (hasNext) {
      await skipNext();
      return;
    }
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (_) {}
  }

  void _loadRecent() {
    final raw = _prefs.getStringList(_kRecentAudio) ?? const [];
    final loaded = <AudioTrack>[];
    for (final entry in raw) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is Map<String, dynamic>) {
          loaded.add(AudioTrack.fromJson(decoded));
        }
      } catch (_) {}
    }
    _recentTracks = loaded;
  }

  Future<void> _recordRecent(AudioTrack track) async {
    _recentTracks.removeWhere((t) => t.id == track.id);
    _recentTracks.insert(0, track);
    if (_recentTracks.length > _maxRecent) {
      _recentTracks.removeRange(_maxRecent, _recentTracks.length);
    }
    await _prefs.setStringList(
      _kRecentAudio,
      _recentTracks.map((t) => jsonEncode(t.toJson())).toList(),
    );
  }

  Future<void> playTrack(
    AudioTrack track, {
    List<AudioTrack>? queue,
  }) async {
    final activeQueue = (queue != null && queue.isNotEmpty) ? queue : [track];
    final idx = activeQueue.indexWhere((t) => t.id == track.id);
    _queue = List<AudioTrack>.from(activeQueue);
    _currentIndex = idx >= 0 ? idx : 0;
    await _loadAndPlayIndex(_currentIndex);
  }

  Future<void> _loadAndPlayIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    final myLoadId = ++_loadId;
    final track = _queue[index];
    _currentIndex = index;
    _currentTrack = track;
    _position = Duration.zero;
    _duration = Duration.zero;
    _error = null;
    _isBuffering = true;
    _notify();

    try {
      var streamUrl = track.url;
      if (track.isWikiFile) {
        streamUrl = await _api.resolveAudioFileUrl(track.site, track.url);
      }
      if (_disposed || myLoadId != _loadId) return;

      await _player.setUrl(streamUrl);
      if (_disposed || myLoadId != _loadId) return;

      if (_speed != 1.0) {
        await _player.setSpeed(_speed);
        if (_disposed || myLoadId != _loadId) return;
      }
      await _recordRecent(track);
      if (_disposed || myLoadId != _loadId) return;

      _isBuffering = false;
      _notify();
      await _player.play();
    } catch (_) {
      if (_disposed || myLoadId != _loadId) return;
      _isBuffering = false;
      _isPlaying = false;
      _error = 'Could not play "${track.title}". Check your connection and try again.';
      _notify();
    }
  }

  Future<void> togglePlayPause() async {
    final track = _currentTrack;
    if (track == null) return;
    if (_error != null) {
      await _loadAndPlayIndex(_currentIndex);
      return;
    }
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        await _player.play();
      }
    } catch (_) {
      _error = 'Playback error for "${track.title}". Tap to retry.';
      _isPlaying = false;
      _notify();
    }
  }

  Future<void> seek(Duration target) async {
    final clamped = target < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && target > _duration
            ? _duration
            : target);
    _position = clamped;
    _notify();
    try {
      await _player.seek(clamped);
    } catch (_) {}
  }

  Future<void> skipNext() async {
    if (!hasNext) return;
    await _loadAndPlayIndex(_currentIndex + 1);
  }

  Future<void> skipPrevious() async {
    if (_position.inSeconds > 5) {
      await seek(Duration.zero);
      return;
    }
    if (!hasPrevious) return;
    await _loadAndPlayIndex(_currentIndex - 1);
  }

  Future<void> setSpeed(double newSpeed) async {
    _speed = newSpeed;
    _notify();
    if (_currentTrack != null) {
      try {
        await _player.setSpeed(newSpeed);
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    ++_loadId;
    _currentTrack = null;
    _queue = const [];
    _currentIndex = -1;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isPlaying = false;
    _isBuffering = false;
    _error = null;
    _notify();
    try {
      await _player.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_player.dispose());
    super.dispose();
  }
}
