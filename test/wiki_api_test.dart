import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vanipedia_app/models/models.dart';
import 'package:vanipedia_app/services/page_cache.dart';
import 'package:vanipedia_app/services/wiki_api.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('vanipedia_cache_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('fetchPage parses sections and extracts direct and File: audio tracks', () async {
    final client = MockClient((req) async {
      expect(req.url.host, 'vanisource.org');
      expect(req.url.queryParameters['action'], 'parse');
      return http.Response(
        jsonEncode({
          'parse': {
            'title': '660307 - Lecture BG 02.12 - New York',
            'text': '''
              <div>
                <p>Lecture transcript</p>
                <audio><source src="https://cdn.example.org/bg_02_12.mp3" type="audio/mpeg"/></audio>
                <a href="/wiki/File:660307BG-NY_1.mp3">Listen Part 1</a>
              </div>
            ''',
            'sections': [
              {'toclevel': 1, 'line': 'Transcript', 'anchor': 'Transcript'},
              {'toclevel': 2, 'line': 'Questions', 'anchor': 'Questions'},
            ],
          }
        }),
        200,
      );
    });

    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final page = await api.fetchPage(
      const WikiPageRef(WikiSite.vanisource, '660307 - Lecture BG 02.12 - New York'),
    );

    expect(page.sections.length, 2);
    expect(page.sections.first.line, 'Transcript');
    expect(page.audioTracks.length, 2);
    expect(page.audioTracks[0].url, 'https://cdn.example.org/bg_02_12.mp3');
    expect(page.audioTracks[0].isWikiFile, isFalse);
    expect(page.audioTracks[1].url, 'File:660307BG-NY_1.mp3');
    expect(page.audioTracks[1].isWikiFile, isTrue);
  });

  test('fetchPage loads subcategories and members for Category: pages', () async {
    final client = MockClient((req) async {
      expect(req.url.host, 'vaniquotes.org');
      if (req.url.queryParameters['action'] == 'parse') {
        return http.Response(
          jsonEncode({
            'parse': {
              'title': 'Category:Krsna Is God',
              'text': '<p>Quotes about Krsna</p>',
              'sections': [],
            }
          }),
          200,
        );
      }
      expect(req.url.queryParameters['list'], 'categorymembers');
      return http.Response(
        jsonEncode({
          'continue': {'cmcontinue': 'next_token_1'},
          'query': {
            'categorymembers': [
              {'title': 'Category:Accepting Krsna As God', 'type': 'subcat'},
              {'title': 'Krsna Is The Supreme Personality of Godhead', 'type': 'page'},
            ],
          },
        }),
        200,
      );
    });

    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final page = await api.fetchPage(
      const WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
    );

    expect(page.subcategories, ['Category:Accepting Krsna As God']);
    expect(page.categoryMembers, ['Krsna Is The Supreme Personality of Godhead']);
    expect(page.categoryContinue, 'next_token_1');
  });

  test('resolveAudioFileUrl resolves MediaWiki File: imageinfo url', () async {
    final client = MockClient((req) async {
      expect(req.url.host, 'vanimedia.org');
      expect(req.url.queryParameters['prop'], 'imageinfo');
      return http.Response(
        jsonEncode({
          'query': {
            'pages': [
              {
                'title': 'File:660307BG-NY_1.mp3',
                'imageinfo': [
                  {'url': 'https://vanimedia.org/w/images/660307BG-NY_1.mp3'}
                ]
              }
            ]
          }
        }),
        200,
      );
    });

    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final url = await api.resolveAudioFileUrl(
      WikiSite.vanimedia,
      'File:660307BG-NY_1.mp3',
    );
    expect(url, 'https://vanimedia.org/w/images/660307BG-NY_1.mp3');
  });

  test('fetchAudioLibrary queries vanimedia allimages audio files', () async {
    final client = MockClient((req) async {
      if (req.url.host == 'vanimedia.org' &&
          req.url.queryParameters['list'] == 'allimages') {
        return http.Response(
          jsonEncode({
            'query': {
              'allimages': [
                {
                  'name': '660307BG_New_York.mp3',
                  'url': 'https://vanimedia.org/w/images/660307BG_New_York.mp3',
                  'descriptionurl': 'https://vanimedia.org/wiki/File:660307BG_New_York.mp3',
                }
              ]
            }
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'parse': {'title': 'Audio', 'text': ''}}), 200);
    });

    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final tracks = await api.fetchAudioLibrary();
    expect(tracks, isNotEmpty);
    expect(tracks.first.url, 'https://vanimedia.org/w/images/660307BG_New_York.mp3');
    expect(tracks.first.title, '660307BG New York');
    expect(
      tracks.first.sourcePage,
      const WikiPageRef(WikiSite.vanimedia, 'File:660307BG New York.mp3'),
    );
  });

  test('fetchAudioLibrary throws WikiException when all sources fail', () async {
    final failingClient =
        MockClient((_) async => throw const SocketException('offline'));
    final api = WikiApi(client: failingClient, cache: PageCache(directory: tempDir));
    await expectLater(api.fetchAudioLibrary(), throwsA(isA<WikiException>()));
  });

  test('resolveAudioFileUrl throws WikiException when imageinfo is missing', () async {
    final client = MockClient((_) async => http.Response(
          jsonEncode({'query': {'pages': [{'title': 'File:Missing.mp3'}]}}),
          200,
        ));
    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    await expectLater(
      api.resolveAudioFileUrl(WikiSite.vanimedia, 'File:Missing.mp3'),
      throwsA(isA<WikiException>()),
    );
  });

  test('fetchPage returns category members even when Category parse returns missingtitle', () async {
    final client = MockClient((req) async {
      if (req.url.queryParameters['action'] == 'parse') {
        return http.Response(
          jsonEncode({
            'error': {'code': 'missingtitle', 'info': "The page you specified doesn't exist."}
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'query': {
            'categorymembers': [
              {'title': 'Krsna Is Supreme', 'type': 'page'},
            ],
          }
        }),
        200,
      );
    });
    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final page = await api.fetchPage(
      const WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
    );
    expect(page.categoryMembers, ['Krsna Is Supreme']);
    expect(page.html, '');
  });

  test('fetchCategoryMore and search return expected results', () async {
    final client = MockClient((req) async {
      if (req.url.queryParameters['list'] == 'categorymembers') {
        return http.Response(
          jsonEncode({
            'query': {
              'categorymembers': [
                {'title': 'Category:Sub2', 'type': 'subcat'},
                {'title': 'Member 2', 'type': 'page'},
              ]
            }
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'query': {
            'search': [
              {'title': 'Krishna is God', 'snippet': '<b>Krishna</b> is God'}
            ]
          }
        }),
        200,
      );
    });
    final api = WikiApi(client: client, cache: PageCache(directory: tempDir));
    final more = await api.fetchCategoryMore(
      const WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
      'tok',
    );
    expect(more.subcategories, ['Category:Sub2']);
    expect(more.members, ['Member 2']);

    final hits = await api.search('Krishna', SearchScope.text, site: WikiSite.vaniquotes);
    expect(hits.single.ref, const WikiPageRef(WikiSite.vaniquotes, 'Krishna is God'));
    expect(hits.single.snippet, 'Krishna is God');
  });

  test('fetchPage returns stale offline cache copy when network fails', () async {
    final cache = PageCache(directory: tempDir);
    const ref = WikiPageRef(WikiSite.vanipedia, 'Main Page');
    await cache.write(
      const WikiPage(
        ref: ref,
        title: 'Main Page',
        html: '<p>Cached wisdom</p>',
      ),
      savedAt: DateTime.now().subtract(const Duration(hours: 48)),
    );

    final failingClient = MockClient((_) async => throw const SocketException('offline'));
    final api = WikiApi(client: failingClient, cache: cache);

    final page = await api.fetchPage(ref);
    expect(page.isOfflineCopy, isTrue);
    expect(page.html, contains('Cached wisdom'));
  });
}
