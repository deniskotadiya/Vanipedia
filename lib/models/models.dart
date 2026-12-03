enum WikiSite {
  vanipedia(
    id: 'vanipedia',
    label: 'Vanipedia',
    baseUrl: 'https://vanipedia.org',
    mainPageTitle: 'Main Page',
  ),
  vanisource(
    id: 'vanisource',
    label: 'Vanisource',
    baseUrl: 'https://vanisource.org',
    mainPageTitle: 'Main Page',
  ),
  vaniquotes(
    id: 'vaniquotes',
    label: 'Vaniquotes',
    baseUrl: 'https://vaniquotes.org',
    mainPageTitle: 'Main Page',
  ),
  vanimedia(
    id: 'vanimedia',
    label: 'Vanimedia',
    baseUrl: 'https://vanimedia.org',
    mainPageTitle: 'Main Page',
  );

  const WikiSite({
    required this.id,
    required this.label,
    required this.baseUrl,
    required this.mainPageTitle,
  });

  final String id;
  final String label;
  final String baseUrl;
  final String mainPageTitle;

  String get apiUrl => '$baseUrl/w/api.php';
  WikiPageRef get mainPage => WikiPageRef(this, mainPageTitle);

  static WikiSite? fromHost(String host) {
    final normalized = host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    for (final site in values) {
      if (Uri.parse(site.baseUrl).host == normalized) {
        return site;
      }
    }
    return null;
  }

  static WikiSite fromId(String id) {
    for (final site in values) {
      if (site.id == id) return site;
    }
    return WikiSite.vanipedia;
  }
}

class WikiPageRef {
  const WikiPageRef(this.site, this.title);

  final WikiSite site;
  final String title;

  bool get isCategory => title.startsWith('Category:');

  String get webUrl =>
      '${site.baseUrl}/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}';

  String encode() => '${site.id}|$title';

  static WikiPageRef decode(String raw) {
    final idx = raw.indexOf('|');
    if (idx > 0) {
      final candidate = raw.substring(0, idx);
      for (final site in WikiSite.values) {
        if (site.id == candidate) {
          return WikiPageRef(site, raw.substring(idx + 1));
        }
      }
    }
    return WikiPageRef(WikiSite.vanipedia, raw);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WikiPageRef && site == other.site && title == other.title;

  @override
  int get hashCode => Object.hash(site, title);

  @override
  String toString() => encode();
}

class WikiSection {
  const WikiSection({
    required this.level,
    required this.line,
    required this.anchor,
  });

  final int level;
  final String line;
  final String anchor;

  Map<String, dynamic> toJson() => {
        'level': level,
        'line': line,
        'anchor': anchor,
      };

  factory WikiSection.fromJson(Map<String, dynamic> json) => WikiSection(
        level: (json['level'] as num?)?.toInt() ?? 2,
        line: (json['line'] ?? '').toString(),
        anchor: (json['anchor'] ?? '').toString(),
      );
}

class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.title,
    required this.url,
    this.isWikiFile = false,
    this.site = WikiSite.vanimedia,
    this.sourcePage,
  });

  final String id;
  final String title;
  final String url;
  final bool isWikiFile;
  final WikiSite site;
  final WikiPageRef? sourcePage;

  AudioTrack copyWith({
    String? id,
    String? title,
    String? url,
    bool? isWikiFile,
    WikiSite? site,
    WikiPageRef? sourcePage,
  }) =>
      AudioTrack(
        id: id ?? this.id,
        title: title ?? this.title,
        url: url ?? this.url,
        isWikiFile: isWikiFile ?? this.isWikiFile,
        site: site ?? this.site,
        sourcePage: sourcePage ?? this.sourcePage,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'isWikiFile': isWikiFile,
        'site': site.id,
        if (sourcePage != null) 'sourcePage': sourcePage!.encode(),
      };

  factory AudioTrack.fromJson(Map<String, dynamic> json) => AudioTrack(
        id: (json['id'] ?? json['url'] ?? '').toString(),
        title: (json['title'] ?? 'Audio').toString(),
        url: (json['url'] ?? '').toString(),
        isWikiFile: json['isWikiFile'] == true,
        site: WikiSite.fromId((json['site'] ?? 'vanimedia').toString()),
        sourcePage: json['sourcePage'] is String
            ? WikiPageRef.decode(json['sourcePage'] as String)
            : null,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is AudioTrack && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class WikiPage {
  const WikiPage({
    required this.ref,
    required this.title,
    required this.html,
    this.sections = const [],
    this.audioTracks = const [],
    this.subcategories = const [],
    this.categoryMembers = const [],
    this.categoryContinue,
    this.isOfflineCopy = false,
  });

  final WikiPageRef ref;
  final String title;
  final String html;
  final List<WikiSection> sections;
  final List<AudioTrack> audioTracks;
  final List<String> subcategories;
  final List<String> categoryMembers;
  final String? categoryContinue;

  /// True when the network failed and a cached copy is shown instead.
  final bool isOfflineCopy;

  WikiPage copyWith({
    WikiPageRef? ref,
    String? title,
    String? html,
    List<WikiSection>? sections,
    List<AudioTrack>? audioTracks,
    List<String>? subcategories,
    List<String>? categoryMembers,
    String? categoryContinue,
    bool? isOfflineCopy,
  }) =>
      WikiPage(
        ref: ref ?? this.ref,
        title: title ?? this.title,
        html: html ?? this.html,
        sections: sections ?? this.sections,
        audioTracks: audioTracks ?? this.audioTracks,
        subcategories: subcategories ?? this.subcategories,
        categoryMembers: categoryMembers ?? this.categoryMembers,
        categoryContinue: categoryContinue ?? this.categoryContinue,
        isOfflineCopy: isOfflineCopy ?? this.isOfflineCopy,
      );
}

enum SearchScope { titles, text, categories }

class SearchHit {
  const SearchHit({
    required this.ref,
    this.snippet = '',
    this.isCategory = false,
  });

  final WikiPageRef ref;
  final String snippet;
  final bool isCategory;

  String get title => ref.title;
}

class WikiException implements Exception {
  WikiException(this.message);
  final String message;
  @override
  String toString() => message;
}
