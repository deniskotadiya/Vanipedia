import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vanipedia_app/app.dart';
import 'package:vanipedia_app/models/models.dart';
import 'package:vanipedia_app/screens/page_screen.dart';
import 'package:vanipedia_app/services/wiki_api.dart';
import 'package:vanipedia_app/state/audio_controller.dart';
import 'package:vanipedia_app/state/library_controller.dart';
import 'package:vanipedia_app/state/settings_controller.dart';
import 'package:vanipedia_app/widgets/mini_audio_bar.dart';

class _TestWikiApi extends WikiApi {
  _TestWikiApi({this.onFetchPage, this.onFetchCategoryMore, this.onSearch});

  final Future<WikiPage> Function(WikiPageRef ref)? onFetchPage;
  final Future<({List<String> subcategories, List<String> members, String? nextContinue})>
      Function(WikiPageRef ref, String cmcontinue)? onFetchCategoryMore;
  final Future<List<SearchHit>> Function(String query, SearchScope scope, WikiSite site)?
      onSearch;

  @override
  Future<List<AudioTrack>> fetchAudioLibrary() async => const [];

  @override
  Future<WikiPage> fetchPage(WikiPageRef ref, {bool forceRefresh = false}) async {
    if (onFetchPage != null) return onFetchPage!(ref);
    return super.fetchPage(ref, forceRefresh: forceRefresh);
  }

  @override
  Future<({List<String> subcategories, List<String> members, String? nextContinue})>
      fetchCategoryMore(WikiPageRef ref, String cmcontinue) async {
    if (onFetchCategoryMore != null) return onFetchCategoryMore!(ref, cmcontinue);
    return super.fetchCategoryMore(ref, cmcontinue);
  }

  @override
  Future<List<SearchHit>> search(
    String query,
    SearchScope scope, {
    WikiSite site = WikiSite.vanipedia,
  }) async {
    if (onSearch != null) return onSearch!(query, scope, site);
    return super.search(query, scope, site: site);
  }
}

class _TestPlayerAdapter implements AudioPlayerAdapter {
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration?>.broadcast();
  final _play = StreamController<bool>.broadcast();
  final _buf = StreamController<bool>.broadcast();
  final _done = StreamController<void>.broadcast();

  @override
  Stream<Duration> get positionStream => _pos.stream;
  @override
  Stream<Duration?> get durationStream => _dur.stream;
  @override
  Stream<bool> get playingStream => _play.stream;
  @override
  Stream<bool> get bufferingStream => _buf.stream;
  @override
  Stream<void> get completedStream => _done.stream;

  @override
  Future<void> setUrl(String url) async {
    _dur.add(const Duration(minutes: 5));
  }

  @override
  Future<void> play() async => _play.add(true);
  @override
  Future<void> pause() async => _play.add(false);
  @override
  Future<void> seek(Duration position) async => _pos.add(position);
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> stop() async => _play.add(false);

  @override
  Future<void> dispose() async {
    await _pos.close();
    await _dur.close();
    await _play.close();
    await _buf.close();
    await _done.close();
  }
}

Future<AudioController> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final mockApi = _TestWikiApi();
  final audio = AudioController(prefs, mockApi, player: _TestPlayerAdapter());
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(create: (_) => LibraryController(prefs)),
        Provider<WikiApi>.value(value: mockApi),
        ChangeNotifierProvider<AudioController>.value(value: audio),
      ],
      child: const VanipediaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return audio;
}

void main() {
  testWidgets('HomeShell renders 5 tabs and Know About God discovery cards', (tester) async {
    final audio = await _pumpApp(tester);
    addTearDown(audio.dispose);

    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Know About God & Kṛṣṇa'), findsOneWidget);
    expect(find.text('Who Is God / Kṛṣṇa?'), findsOneWidget);
  });

  testWidgets('Tab navigation and Sepia theme switching update MaterialApp', (tester) async {
    final audio = await _pumpApp(tester);
    addTearDown(audio.dispose);

    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(find.text('Listen to Lectures'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sepia'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF3E8D2));
  });

  testWidgets('MiniAudioBar appears while playing and hides when stopped', (tester) async {
    final audio = await _pumpApp(tester);
    addTearDown(audio.dispose);

    final miniBarTitle = find.descendant(
      of: find.byType(MiniAudioBar),
      matching: find.text('Sample Bhagavad-gita Lecture'),
    );
    expect(miniBarTitle, findsNothing);

    await audio.playTrack(const AudioTrack(
      id: 'https://cdn.example.org/bg1.mp3',
      title: 'Sample Bhagavad-gita Lecture',
      url: 'https://cdn.example.org/bg1.mp3',
    ));
    await tester.pumpAndSettle();

    expect(miniBarTitle, findsOneWidget);

    await audio.stop();
    await tester.pumpAndSettle();
    expect(miniBarTitle, findsNothing);
  });

  testWidgets('PageScreen renders fallback search results when curated page is missing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = _TestWikiApi(
      onFetchPage: (_) async => throw WikiException('Page not found'),
      onSearch: (q, _, site) async => [
        SearchHit(ref: WikiPageRef(site, 'Prayers of Queen Kunti'), snippet: 'Devotional prayers'),
      ],
    );
    final audio = AudioController(prefs, api, player: _TestPlayerAdapter());
    addTearDown(audio.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
          ChangeNotifierProvider(create: (_) => LibraryController(prefs)),
          Provider<WikiApi>.value(value: api),
          ChangeNotifierProvider<AudioController>.value(value: audio),
        ],
        child: const MaterialApp(
          home: PageScreen(
            ref: WikiPageRef(WikiSite.vaniquotes, 'Category:Missing'),
            fallbackSearch: 'Prayers',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Related results for "Prayers"'), findsOneWidget);
    expect(find.text('Prayers of Queen Kunti'), findsOneWidget);
  });

  testWidgets('PageScreen renders Category subcategories, members, Load more, and MiniAudioBar SafeArea', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = _TestWikiApi(
      onFetchPage: (ref) async => WikiPage(
        ref: ref,
        title: ref.title,
        html: '',
        subcategories: const ['Category:Sub1'],
        categoryMembers: const ['Page One'],
        categoryContinue: 'tok2',
      ),
      onFetchCategoryMore: (_, __) async => (
        subcategories: const ['Category:Sub2'],
        members: const ['Page Two'],
        nextContinue: null,
      ),
    );
    final audio = AudioController(prefs, api, player: _TestPlayerAdapter());
    addTearDown(audio.dispose);
    await audio.playTrack(const AudioTrack(
      id: 'https://cdn.example.org/p.mp3',
      title: 'Playing Lecture',
      url: 'https://cdn.example.org/p.mp3',
    ));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
          ChangeNotifierProvider(create: (_) => LibraryController(prefs)),
          Provider<WikiApi>.value(value: api),
          ChangeNotifierProvider<AudioController>.value(value: audio),
        ],
        child: const MaterialApp(
          home: PageScreen(
            ref: WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sub1'), findsOneWidget);
    expect(find.text('Page One'), findsOneWidget);

    final miniBar = tester.widget<MiniAudioBar>(find.byType(MiniAudioBar));
    expect(miniBar.safeBottom, isTrue);

    await tester.tap(find.text('Load more pages'));
    await tester.pumpAndSettle();

    expect(find.text('Sub2'), findsOneWidget);
    expect(find.text('Page Two'), findsOneWidget);
  });
}
