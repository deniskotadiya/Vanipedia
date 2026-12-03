import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

class CachedPage {
  const CachedPage(this.page, this.savedAt);
  final WikiPage page;
  final DateTime savedAt;
}

/// File-based cache keyed by (WikiSite, title) so visited pages work offline.
class PageCache {
  PageCache({Directory? directory}) : _customDir = directory;

  final Directory? _customDir;
  Directory? _dir;

  Future<Directory?> _directory() async {
    if (_customDir != null) {
      if (!await _customDir.exists()) {
        await _customDir.create(recursive: true);
      }
      return _customDir;
    }
    if (kIsWeb) return null;
    if (_dir != null) return _dir;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/pages');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  String _fileName(WikiPageRef ref) {
    final e = base64Url.encode(utf8.encode(ref.encode())).replaceAll('=', '');
    return '${e.length > 180 ? e.substring(0, 180) : e}.json';
  }

  Future<CachedPage?> read(WikiPageRef ref) async {
    try {
      final d = await _directory();
      if (d == null) return null;
      final f = File('${d.path}/${_fileName(ref)}');
      if (!await f.exists()) return null;
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final sections = ((m['sections'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(WikiSection.fromJson)
          .toList();
      final tracks = ((m['audioTracks'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AudioTrack.fromJson)
          .toList();
      final subcategories = ((m['subcategories'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList();
      final members = ((m['categoryMembers'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList();
      return CachedPage(
        WikiPage(
          ref: ref,
          title: (m['title'] ?? ref.title).toString(),
          html: (m['html'] ?? '').toString(),
          sections: sections,
          audioTracks: tracks,
          subcategories: subcategories,
          categoryMembers: members,
          categoryContinue: m['categoryContinue'] as String?,
        ),
        DateTime.parse(m['savedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(WikiPage page, {DateTime? savedAt}) async {
    try {
      final d = await _directory();
      if (d == null) return;
      final f = File('${d.path}/${_fileName(page.ref)}');
      await f.writeAsString(jsonEncode({
        'ref': page.ref.encode(),
        'title': page.title,
        'html': page.html,
        'sections': page.sections.map((s) => s.toJson()).toList(),
        'audioTracks': page.audioTracks.map((t) => t.toJson()).toList(),
        'subcategories': page.subcategories,
        'categoryMembers': page.categoryMembers,
        if (page.categoryContinue != null)
          'categoryContinue': page.categoryContinue,
        'savedAt': (savedAt ?? DateTime.now()).toIso8601String(),
      }));
    } catch (_) {
      // Caching is best-effort.
    }
  }

  Future<void> clear() async {
    try {
      final d = await _directory();
      if (d != null && await d.exists()) {
        if (_customDir != null) {
          await for (final entity in d.list()) {
            await entity.delete(recursive: true);
          }
        } else {
          await d.delete(recursive: true);
          _dir = null;
        }
      }
    } catch (_) {}
  }
}
