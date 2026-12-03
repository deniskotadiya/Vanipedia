import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vanipedia_app/models/models.dart';
import 'package:vanipedia_app/services/wiki_api.dart';
import 'package:vanipedia_app/state/audio_controller.dart';
import 'package:vanipedia_app/state/library_controller.dart';

class _FakePlayerAdapter implements AudioPlayerAdapter {
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration?>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<void>.broadcast();

  String? lastUrl;
  double speed = 1.0;
  bool playing = false;
  bool failLoad = false;
  bool failStop = false;
  Completer<void>? gateSetUrl;

  @override
  Stream<Duration> get positionStream => _pos.stream;

  @override
  Stream<Duration?> get durationStream => _dur.stream;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Stream<bool> get bufferingStream => _buffering.stream;

  @override
  Stream<void> get completedStream => _completed.stream;

  @override
  Future<void> setUrl(String url) async {
    if (gateSetUrl != null) await gateSetUrl!.future;
    if (failLoad) throw Exception('load failed');
    lastUrl = url;
    _dur.add(const Duration(minutes: 10));
  }

  @override
  Future<void> play() async {
    playing = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async {
    _pos.add(position);
  }

  @override
  Future<void> setSpeed(double newSpeed) async {
    speed = newSpeed;
  }

  @override
  Future<void> stop() async {
    if (failStop) throw Exception('stop failed');
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> dispose() async {
    await _pos.close();
    await _dur.close();
    await _playing.close();
    await _buffering.close();
    await _completed.close();
  }
}

void main() {
  group('LibraryController', () {
    test('reads legacy plain strings as vanipedia and toggles bookmarks', () async {
      SharedPreferences.setMockInitialValues({
        'bookmarks': ['Main Page', 'vanisource|Bg. 2.13'],
        'history': ['Who Is Śrīla Prabhupāda'],
      });
      final prefs = await SharedPreferences.getInstance();
      final lib = LibraryController(prefs);

      expect(lib.bookmarks.length, 2);
      expect(lib.bookmarks[0], const WikiPageRef(WikiSite.vanipedia, 'Main Page'));
      expect(lib.bookmarks[1], const WikiPageRef(WikiSite.vanisource, 'Bg. 2.13'));

      const ref = WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God');
      await lib.toggleBookmark(ref);
      expect(lib.isBookmarked(ref), isTrue);
      expect(lib.bookmarks.first, ref);

      await lib.addHistory(ref);
      expect(lib.history.first, ref);
    });
  });

  group('AudioController', () {
    test('resolves File: audio via WikiApi, persists recent tracks, and updates speed', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'query': {
              'pages': [
                {
                  'imageinfo': [
                    {'url': 'https://vanimedia.org/w/images/Talk1.mp3'}
                  ]
                }
              ]
            }
          }),
          200,
        );
      });
      final api = WikiApi(client: client);
      final adapter = _FakePlayerAdapter();
      final ctrl = AudioController(prefs, api, player: adapter);
      addTearDown(ctrl.dispose);

      const t1 = AudioTrack(
        id: 'vanimedia|File:Talk1.mp3',
        title: 'Talk 1',
        url: 'File:Talk1.mp3',
        isWikiFile: true,
        site: WikiSite.vanimedia,
      );
      const t2 = AudioTrack(
        id: 'https://cdn.example.org/talk2.mp3',
        title: 'Talk 2',
        url: 'https://cdn.example.org/talk2.mp3',
      );

      await ctrl.playTrack(t1, queue: const [t1, t2]);
      expect(adapter.lastUrl, 'https://vanimedia.org/w/images/Talk1.mp3');
      expect(ctrl.currentTrack?.title, 'Talk 1');
      expect(ctrl.recentTracks.first.id, t1.id);

      await ctrl.setSpeed(1.25);
      expect(ctrl.speed, 1.25);
      expect(adapter.speed, 1.25);

      await ctrl.skipNext();
      expect(adapter.lastUrl, 'https://cdn.example.org/talk2.mp3');
      expect(ctrl.currentIndex, 1);
    });

    test('surfaces error string when audio fails to load', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final adapter = _FakePlayerAdapter()..failLoad = true;
      final ctrl = AudioController(prefs, WikiApi(), player: adapter);
      addTearDown(ctrl.dispose);

      await ctrl.playTrack(const AudioTrack(
        id: 'https://cdn.example.org/bad.mp3',
        title: 'Broken Lecture',
        url: 'https://cdn.example.org/bad.mp3',
      ));

      expect(ctrl.error, isNotNull);
      expect(ctrl.error, contains('Could not play'));
    });

    test('stop() clears currentTrack even if adapter.stop throws and cancels stale load', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final gate = Completer<void>();
      final adapter = _FakePlayerAdapter()
        ..failStop = true
        ..gateSetUrl = gate;
      final ctrl = AudioController(prefs, WikiApi(), player: adapter);
      addTearDown(ctrl.dispose);

      final pending = ctrl.playTrack(const AudioTrack(
        id: 'https://cdn.example.org/slow.mp3',
        title: 'Slow Track',
        url: 'https://cdn.example.org/slow.mp3',
      ));
      await ctrl.stop();
      expect(ctrl.currentTrack, isNull);

      gate.complete();
      await pending;
      expect(ctrl.currentTrack, isNull);
      expect(adapter.playing, isFalse);
    });
  });
}
