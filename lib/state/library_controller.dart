import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Bookmarks and reading history across Vanipedia and sister wikis, stored locally.
class LibraryController extends ChangeNotifier {
  LibraryController(this._prefs) {
    _bookmarks = (_prefs.getStringList(_kBookmarks) ?? const [])
        .map(WikiPageRef.decode)
        .toList();
    _history = (_prefs.getStringList(_kHistory) ?? const [])
        .map(WikiPageRef.decode)
        .toList();
  }

  static const _kBookmarks = 'bookmarks';
  static const _kHistory = 'history';
  static const _maxHistory = 100;

  final SharedPreferences _prefs;
  late List<WikiPageRef> _bookmarks;
  late List<WikiPageRef> _history;

  List<WikiPageRef> get bookmarks => List.unmodifiable(_bookmarks);
  List<WikiPageRef> get history => List.unmodifiable(_history);

  bool isBookmarked(WikiPageRef ref) => _bookmarks.contains(ref);

  Future<void> toggleBookmark(WikiPageRef ref) async {
    if (!_bookmarks.remove(ref)) {
      _bookmarks.insert(0, ref);
    }
    notifyListeners();
    await _prefs.setStringList(
      _kBookmarks,
      _bookmarks.map((e) => e.encode()).toList(),
    );
  }

  Future<void> addHistory(WikiPageRef ref) async {
    _history.remove(ref);
    _history.insert(0, ref);
    if (_history.length > _maxHistory) {
      _history.removeRange(_maxHistory, _history.length);
    }
    notifyListeners();
    await _prefs.setStringList(
      _kHistory,
      _history.map((e) => e.encode()).toList(),
    );
  }

  Future<void> clearHistory() async {
    _history.clear();
    notifyListeners();
    await _prefs.setStringList(_kHistory, const []);
  }
}
