import 'dart:async';
import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/wiki_links.dart';
import '../models/models.dart';
import 'page_cache.dart';

/// Talks to the MediaWiki Action API across vanipedia.org and sister wikis.
class WikiApi {
  WikiApi({http.Client? client, PageCache? cache})
      : _client = client ?? http.Client(),
        _cache = cache ?? PageCache();

  final http.Client _client;
  final PageCache _cache;

  Future<Map<String, dynamic>> _get(
    WikiSite site,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse(site.apiUrl).replace(queryParameters: {
      ...params,
      'format': 'json',
      'formatversion': '2',
    });
    final res = await _client
        .get(uri, headers: {'User-Agent': AppConfig.userAgent})
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw WikiException('Server returned ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) {
      throw WikiException('Unexpected response from server');
    }
    final error = json['error'];
    if (error is Map) {
      throw WikiException(error['info']?.toString() ?? 'API error');
    }
    return json;
  }

  /// Fetches rendered HTML, sections, extracted audio links, and (for Category:
  /// pages) subcategories + member pages. Uses a 24h disk cache and falls back
  /// to a stale copy when offline.
  Future<WikiPage> fetchPage(
    WikiPageRef ref, {
    bool forceRefresh = false,
  }) async {
    final cached = await _cache.read(ref);
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.savedAt) < AppConfig.cacheMaxAge) {
      return cached.page;
    }
    try {
      String html = '';
      String resolvedTitle = ref.title;
      var sections = const <WikiSection>[];
      var audioTracks = const <AudioTrack>[];
      WikiException? parseError;

      try {
        final json = await _get(ref.site, {
          'action': 'parse',
          'page': ref.title,
          'prop': 'text|sections|displaytitle',
          'redirects': '1',
          'disableeditsection': '1',
          'disablelimitreport': '1',
          'disabletoc': '1',
        });
        final parse = json['parse'];
        if (parse is! Map || parse['text'] is! String) {
          throw WikiException('Page not found');
        }
        html = parse['text'] as String;
        resolvedTitle = (parse['title'] ?? ref.title).toString();
        sections = ((parse['sections'] as List?) ?? const [])
            .whereType<Map>()
            .map((s) => WikiSection(
                  level: int.tryParse('${s['toclevel'] ?? 2}') ?? 2,
                  line: _stripHtml((s['line'] ?? '').toString()),
                  anchor: (s['anchor'] ?? '').toString(),
                ))
            .where((s) => s.line.isNotEmpty)
            .toList();
        audioTracks = extractAudioTracks(
          html,
          WikiPageRef(ref.site, resolvedTitle),
        );
      } on WikiException catch (e) {
        if (!ref.isCategory) rethrow;
        parseError = e;
      }

      final resolvedRef = WikiPageRef(ref.site, resolvedTitle);
      var subcategories = const <String>[];
      var categoryMembers = const <String>[];
      String? categoryContinue;
      if (resolvedRef.isCategory || ref.isCategory) {
        final cat = await _fetchCategoryMembers(
          ref.site,
          resolvedRef.isCategory ? resolvedRef.title : ref.title,
        );
        subcategories = cat.subcategories;
        categoryMembers = cat.members;
        categoryContinue = cat.nextContinue;
        if (parseError != null &&
            subcategories.isEmpty &&
            categoryMembers.isEmpty) {
          throw parseError;
        }
      }

      final page = WikiPage(
        ref: resolvedRef,
        title: resolvedTitle,
        html: html,
        sections: sections,
        audioTracks: audioTracks,
        subcategories: subcategories,
        categoryMembers: categoryMembers,
        categoryContinue: categoryContinue,
      );
      await _cache.write(page);
      if (ref != resolvedRef) {
        await _cache.write(page.copyWith(ref: ref));
      }
      return page;
    } catch (e) {
      if (cached != null) {
        return cached.page.copyWith(isOfflineCopy: true);
      }
      if (e is WikiException) rethrow;
      throw WikiException(
        'Could not load this page. Check your internet connection.',
      );
    }
  }

  Future<({List<String> subcategories, List<String> members, String? nextContinue})>
      fetchCategoryMore(WikiPageRef ref, String cmcontinue) {
    return _fetchCategoryMembers(ref.site, ref.title, cmcontinue: cmcontinue);
  }

  Future<({List<String> subcategories, List<String> members, String? nextContinue})>
      _fetchCategoryMembers(
    WikiSite site,
    String categoryTitle, {
    String? cmcontinue,
  }) async {
    final json = await _get(site, {
      'action': 'query',
      'list': 'categorymembers',
      'cmtitle': categoryTitle,
      'cmlimit': '100',
      'cmprop': 'title|type',
      if (cmcontinue != null && cmcontinue.isNotEmpty) 'cmcontinue': cmcontinue,
    });
    final list = (json['query']?['categorymembers'] as List?) ?? const [];
    final subcats = <String>[];
    final members = <String>[];
    for (final item in list) {
      if (item is! Map) continue;
      final title = (item['title'] ?? '').toString();
      if (title.isEmpty) continue;
      final type = (item['type'] ?? '').toString();
      if (type == 'subcat' || title.startsWith('Category:')) {
        subcats.add(title);
      } else {
        members.add(title);
      }
    }
    final nextContinue = json['continue'] is Map
        ? (json['continue'] as Map)['cmcontinue']?.toString()
        : null;
    return (
      subcategories: subcats,
      members: members,
      nextContinue: nextContinue,
    );
  }

  /// Resolves a MediaWiki `File:*.mp3` page title to its direct audio URL.
  Future<String> resolveAudioFileUrl(WikiSite site, String fileTitle) async {
    final json = await _get(site, {
      'action': 'query',
      'titles': fileTitle,
      'prop': 'imageinfo',
      'iiprop': 'url',
    });
    final pages = (json['query']?['pages'] as List?) ?? const [];
    for (final p in pages) {
      if (p is! Map) continue;
      final info = (p['imageinfo'] as List?) ?? const [];
      if (info.isNotEmpty && info.first is Map) {
        final url = (info.first as Map)['url']?.toString();
        if (url != null && url.isNotEmpty) return url;
      }
    }
    throw WikiException('Could not resolve audio stream for $fileTitle.');
  }

  /// Fetches playable audio recordings from Vanimedia and Vanipedia audio pages.
  Future<List<AudioTrack>> fetchAudioLibrary() async {
    final tracks = <AudioTrack>[];
    final seenIds = <String>{};
    var anySucceeded = false;

    void addTrack(AudioTrack t) {
      if (seenIds.add(t.id)) tracks.add(t);
    }

    try {
      final json = await _get(WikiSite.vanimedia, {
        'action': 'query',
        'list': 'allimages',
        'aimime': 'audio/mpeg|audio/ogg|audio/mp4',
        'ailimit': '30',
      });
      anySucceeded = true;
      final images = (json['query']?['allimages'] as List?) ?? const [];
      for (final item in images) {
        if (item is! Map) continue;
        final url = (item['url'] ?? '').toString();
        final name = (item['name'] ?? '').toString();
        if (url.isEmpty) continue;
        final descUrl = (item['descriptionurl'] ?? '').toString();
        final descUri = descUrl.isNotEmpty ? Uri.tryParse(descUrl) : null;
        final sourceRef = descUri != null
            ? WikiLinks.pageRefFromUri(
                descUri,
                defaultSite: WikiSite.vanimedia,
              )
            : null;
        addTrack(AudioTrack(
          id: url,
          title: _prettyMediaName(name.isNotEmpty ? name : url),
          url: url,
          site: WikiSite.vanimedia,
          sourcePage: sourceRef,
        ));
      }
    } catch (_) {
      // Continue to fallback page extraction if allimages is unavailable.
    }

    for (final ref in const [
      WikiPageRef(WikiSite.vanipedia, "Śrīla Prabhupāda's Audio Recordings"),
      WikiPageRef(WikiSite.vanimedia, 'Audio'),
    ]) {
      try {
        final page = await fetchPage(ref);
        anySucceeded = true;
        for (final t in page.audioTracks) {
          addTrack(t);
        }
      } catch (_) {
        // Best-effort enrichment.
      }
    }

    if (!anySucceeded && tracks.isEmpty) {
      throw WikiException(
        'Could not load featured audio. Check your internet connection.',
      );
    }
    return tracks;
  }

  Future<List<SearchHit>> search(
    String query,
    SearchScope scope, {
    WikiSite site = WikiSite.vanipedia,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    try {
      switch (scope) {
        case SearchScope.titles:
          final j = await _get(site, {
            'action': 'query',
            'list': 'prefixsearch',
            'pssearch': q,
            'pslimit': '30',
          });
          final list = (j['query']?['prefixsearch'] as List?) ?? const [];
          return list
              .map<SearchHit>(
                (e) => SearchHit(
                  ref: WikiPageRef(site, (e as Map)['title'].toString()),
                ),
              )
              .toList();
        case SearchScope.text:
          final j = await _get(site, {
            'action': 'query',
            'list': 'search',
            'srsearch': q,
            'srlimit': '30',
            'srnamespace': '0',
            'srprop': 'snippet',
          });
          final list = (j['query']?['search'] as List?) ?? const [];
          return list.map<SearchHit>((e) {
            final m = e as Map;
            return SearchHit(
              ref: WikiPageRef(site, m['title'].toString()),
              snippet: _stripHtml((m['snippet'] ?? '').toString()),
            );
          }).toList();
        case SearchScope.categories:
          final prefix = q[0].toUpperCase() + q.substring(1);
          final j = await _get(site, {
            'action': 'query',
            'list': 'allcategories',
            'acprefix': prefix,
            'aclimit': '30',
          });
          final list = (j['query']?['allcategories'] as List?) ?? const [];
          return list.map<SearchHit>((e) {
            final name = (e as Map)['category'].toString();
            return SearchHit(
              ref: WikiPageRef(site, 'Category:$name'),
              isCategory: true,
            );
          }).toList();
      }
    } on WikiException {
      rethrow;
    } on TimeoutException {
      throw WikiException('Search timed out. Please try again.');
    } catch (_) {
      throw WikiException('Search failed. Check your internet connection.');
    }
  }

  /// Extracts direct audio streams and `File:*.mp3` links from MediaWiki HTML.
  static List<AudioTrack> extractAudioTracks(String html, WikiPageRef sourcePage) {
    final doc = html_parser.parse(html);
    final baseUri = Uri.parse(sourcePage.site.baseUrl);
    final tracks = <AudioTrack>[];
    final seen = <String>{};

    void addDirect(Uri uri, String? label) {
      final url = uri.toString();
      if (!seen.add(url)) return;
      final fallback = uri.pathSegments.isNotEmpty
          ? Uri.decodeComponent(uri.pathSegments.last)
          : 'Audio';
      final title = (label != null && label.trim().isNotEmpty)
          ? label.trim()
          : _prettyMediaName(fallback);
      tracks.add(AudioTrack(
        id: url,
        title: title,
        url: url,
        site: sourcePage.site,
        sourcePage: sourcePage,
      ));
    }

    for (final audio in doc.querySelectorAll('audio')) {
      final directSrc = audio.attributes['src'];
      if (directSrc != null && directSrc.isNotEmpty) {
        final resolved = baseUri.resolve(directSrc);
        if (WikiLinks.isDirectAudio(resolved)) {
          addDirect(resolved, audio.attributes['title']);
        }
      }
      for (final source in audio.querySelectorAll('source')) {
        final src = source.attributes['src'];
        if (src == null || src.isEmpty) continue;
        final resolved = baseUri.resolve(src);
        if (WikiLinks.isDirectAudio(resolved)) {
          addDirect(resolved, audio.attributes['title']);
        }
      }
    }

    for (final a in doc.querySelectorAll('a[href]')) {
      final href = a.attributes['href'];
      if (href == null || href.isEmpty) continue;
      final uri = Uri.tryParse(href);
      if (uri == null) continue;
      final resolved = uri.hasScheme ? uri : baseUri.resolveUri(uri);
      if (WikiLinks.isDirectAudio(resolved)) {
        addDirect(resolved, a.text);
        continue;
      }
      final fileTitle = WikiLinks.audioFileTitleFromUri(
        resolved,
        defaultSite: sourcePage.site,
      );
      if (fileTitle != null) {
        final site = (resolved.hasScheme && resolved.host.isNotEmpty)
            ? (WikiSite.fromHost(resolved.host) ?? sourcePage.site)
            : sourcePage.site;
        final id = '${site.id}|$fileTitle';
        if (!seen.add(id)) continue;
        final label = a.text.trim();
        tracks.add(AudioTrack(
          id: id,
          title: label.isNotEmpty
              ? label
              : _prettyMediaName(fileTitle.replaceFirst('File:', '')),
          url: fileTitle,
          isWikiFile: true,
          site: site,
          sourcePage: sourcePage,
        ));
      }
    }

    return tracks;
  }

  Future<void> clearCache() => _cache.clear();

  static String _prettyMediaName(String raw) {
    var s = Uri.decodeComponent(raw);
    s = s.replaceFirst(RegExp(r'\.(mp3|m4a|ogg|wav|aac)$', caseSensitive: false), '');
    return s.replaceAll('_', ' ').trim();
  }

  static String _stripHtml(String s) => s
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}
