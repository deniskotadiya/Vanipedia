import '../models/models.dart';

/// Helpers to decide what to do with a tapped link inside wiki HTML.
class WikiLinks {
  WikiLinks._();

  static const audioExtensions = ['.mp3', '.m4a', '.ogg', '.wav', '.aac'];

  static bool hasAudioExtension(String value) {
    final lower = value.toLowerCase();
    return audioExtensions.any(lower.endsWith);
  }

  /// True only for direct audio stream URLs, never for `/wiki/File:*.mp3` pages.
  static bool isDirectAudio(Uri uri) {
    final path = uri.path;
    if (path.startsWith('/wiki/') || path == '/w/index.php') {
      return false;
    }
    return hasAudioExtension(path);
  }

  static bool isYouTube(Uri uri) =>
      uri.host.contains('youtube.com') || uri.host.contains('youtu.be');

  /// Extracts `File:Name.mp3` if [uri] points to a MediaWiki audio File page.
  static String? audioFileTitleFromUri(
    Uri uri, {
    WikiSite defaultSite = WikiSite.vanipedia,
  }) {
    final ref = pageRefFromUri(uri, defaultSite: defaultSite, preserveFileUnderscores: true);
    if (ref == null) return null;
    if (ref.title.startsWith('File:') && hasAudioExtension(ref.title)) {
      return ref.title;
    }
    return null;
  }

  /// Returns the [WikiPageRef] a URI points to, or null when the link should
  /// not open as an in-app page (external site, special page, edit link...).
  static WikiPageRef? pageRefFromUri(
    Uri uri, {
    WikiSite defaultSite = WikiSite.vanipedia,
    bool preserveFileUnderscores = false,
  }) {
    WikiSite site = defaultSite;
    if (uri.hasScheme && uri.host.isNotEmpty) {
      final matched = WikiSite.fromHost(uri.host);
      if (matched == null) return null;
      site = matched;
    }
    try {
      final path = uri.path;
      if (path.startsWith('/wiki/')) {
        final raw = Uri.decodeComponent(path.substring(6));
        if (raw.isEmpty || raw.startsWith('Special:')) return null;
        final normalized = (preserveFileUnderscores && raw.startsWith('File:'))
            ? raw
            : raw.replaceAll('_', ' ');
        return WikiPageRef(site, normalized);
      }
      if (path == '/w/index.php') {
        final q = uri.queryParameters;
        final title = q['title'];
        if (title != null &&
            title.isNotEmpty &&
            !title.startsWith('Special:') &&
            !q.containsKey('action')) {
          final normalized = (preserveFileUnderscores && title.startsWith('File:'))
              ? title
              : title.replaceAll('_', ' ');
          return WikiPageRef(site, normalized);
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
