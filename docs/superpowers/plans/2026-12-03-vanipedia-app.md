# Vanipedia App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the `vanipedia_app` Dart starter into a runnable Android/iOS Flutter app for exploring Śrīla Prabhupāda's teachings, listening to lectures continuously, and learning about God (Kṛṣṇa), complete with a cohesive Sacred Lotus & Saffron theme and custom lotus app icon.

**Architecture:** Extend the existing `Provider` + MediaWiki Action API (`/w/api.php`) architecture to support all four Vanipedia sister wikis (`vanipedia`, `vanisource`, `vaniquotes`, `vanimedia`), category member listings, `File:` audio resolution, and a persistent app-wide `AudioController` with a docked `MiniAudioBar`. Generate the missing `android/` and `ios/` platform folders via `flutter create .`, configure `AndroidManifest.xml` and `flutter_launcher_icons`, and apply custom Light/Dark/Sepia themes and generated lotus icon assets.

**Tech Stack:** Flutter (`sdk: '>=3.3.0 <4.0.0'`), `provider`, `http`, `shared_preferences`, `path_provider`, `just_audio`, `html`, `flutter_widget_from_html_core`, `url_launcher`, `flutter_launcher_icons`

**Spec:** [docs/superpowers/specs/2026-12-03-vanipedia-app-design.md](file:///Users/squareinfosoft/StudioProjects/vanipedia_app/docs/superpowers/specs/2026-12-03-vanipedia-app-design.md)

## Global Constraints
- Dart SDK constraint: `>=3.3.0 <4.0.0`; Flutter SDK on this machine is at `/Users/squareinfosoft/Documents/flutter/bin/flutter`.
- Content must come solely from official MediaWiki `/w/api.php` endpoints (no HTML scraping of site pages outside `action=parse` / `action=query`).
- Keep `LibraryController` backwards-compatible with plain title strings already saved in `SharedPreferences`.
- No tiny unreadable text inside `assets/icon/app_icon.png` or `assets/icon/app_icon_foreground.png`.
- Do not fabricate a real third-party email in `AppConfig.userAgent`.
- Android `AndroidManifest.xml` must include `android.permission.INTERNET` and `<queries>` for `https` and `http` intents.

## Review Focus
- `/wiki/File:Lecture.mp3` vs direct `https://.../lecture.mp3`: `WikiLinks.isAudio` must return `false` for `/wiki/File:...` description pages and `WikiLinks.audioFileTitleFromUri` must extract `File:...` so `WikiApi.resolveAudioFileUrl` fetches the true stream URL instead of feeding an HTML page to `just_audio`.
- Legacy plain-string bookmarks/history in `SharedPreferences`: `WikiPageRef.decode("Main Page")` must decode to `WikiPageRef(WikiSite.vanipedia, "Main Page")` without throwing.
- Missing curated discovery page with `fallbackSearch`: `PageScreen` must automatically display in-app search results (or redirect cleanly) when `fetchPage` returns "Page not found" for a curated topic carrying `fallbackSearch`.
- `Category:` pages (`Category:Krsna Is God`, `SearchScope.categories`): `WikiApi.fetchPage` must populate `subcategories`, `categoryMembers`, and `categoryContinue` via `action=query&list=categorymembers` so category screens are never blank.
- Offline / error resilience in `WikiApi` & `AudioController`: network failures on `fetchPage` must fall back to stale `PageCache` copies, and `AudioController` must surface readable error strings rather than unhandled async exceptions.

---

### Task 1: Platform Scaffolding, App Icon Assets & Theme Foundation

**Files:**
- Generate: `android/`, `ios/` (via `flutter create .`)
- Modify: `android/app/src/main/AndroidManifest.xml`
- Create: `assets/icon/app_icon.png`, `assets/icon/app_icon_foreground.png`, `assets/images/vanipedia_lotus.png`
- Modify: `pubspec.yaml`
- Modify: `lib/theme.dart`
- Test: `test/theme_test.dart`

**Interfaces:**
- Produces: `AppThemes.light()`, `AppThemes.dark()`, `AppThemes.sepia()` in `lib/theme.dart`, plus runnable `android/`/`ios/` platform folders and generated launcher icons.

- [ ] **Step 1: Generate Flutter platform folders (`android/`, `ios/`)**

Run `/Users/squareinfosoft/Documents/flutter/bin/flutter create . --project-name vanipedia_app --org org.vanipedia` in `/Users/squareinfosoft/StudioProjects/vanipedia_app`.
Verify `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist` exist and `lib/` was preserved untouched.

- [ ] **Step 2: Configure `android/app/src/main/AndroidManifest.xml`**

Add `<uses-permission android:name="android.permission.INTERNET"/>` inside `<manifest>` and add `<queries>` for `https` and `http` `ACTION_VIEW` intents so `url_launcher` works on Android 11+. Set `android:label="Vanipedia"` on `<application>`.

- [ ] **Step 3: Generate lotus app icon & emblem images**

Use `image-generator` to create:
- `assets/icon/app_icon.png` (1024×1024, warm temple-saffron `#C25922` to deep maroon `#7A2E28` radial background with a luminous golden-ivory sacred lotus emblem, centered, crisp vector-like edges, zero text)
- `assets/icon/app_icon_foreground.png` (centered lotus emblem with generous adaptive-icon safe padding on clean transparent or `#7A2E28`-compatible backdrop)
- `assets/images/vanipedia_lotus.png` (square lotus emblem for Explore header & Settings)

- [ ] **Step 4: Update `pubspec.yaml` and run `flutter_launcher_icons`**

Add `assets:` (`assets/images/`, `assets/icon/`), add `flutter_launcher_icons: ^0.14.3` to `dev_dependencies`, and add `flutter_launcher_icons:` config (`android: true`, `ios: true`, `image_path: assets/icon/app_icon.png`, `adaptive_icon_background: "#7A2E28"`, `adaptive_icon_foreground: assets/icon/app_icon_foreground.png`, `remove_alpha_ios: true`).
Run `flutter pub get` and `dart run flutter_launcher_icons` and verify `android/app/src/main/res/mipmap-*/ic_launcher.png` and `ios/Runner/Assets.xcassets/AppIcon.appiconset/` are generated.

- [ ] **Step 5: Write failing theme test (`test/theme_test.dart`)**

```dart
test('AppThemes defines distinct light, dark, and sepia palettes', () {
  final light = AppThemes.light();
  final dark = AppThemes.dark();
  final sepia = AppThemes.sepia();
  expect(light.colorScheme.brightness, Brightness.light);
  expect(dark.colorScheme.brightness, Brightness.dark);
  expect(sepia.scaffoldBackgroundColor, const Color(0xFFF3E8D2));
  expect(light.colorScheme.primary, const Color(0xFFC25922));
});
```

- [ ] **Step 6: Run test to verify failure, then implement Sacred Lotus & Saffron `AppThemes` in `lib/theme.dart`**

Implement `AppThemes.light()`, `AppThemes.dark()`, and `AppThemes.sepia()` with the exact spec colors (`#C25922`, `#7A2E28`, `#D49B38`, `#FBF7F0`, `#F3E8D2`, `#161210`, `#F09A56`), `CardThemeData` (16px rounded corners + subtle outline), `AppBarTheme`, `NavigationBarThemeData`, `ChipThemeData`, and `SliderThemeData`.
Run `flutter test test/theme_test.dart` → PASS.

---

### Task 2: Multi-Wiki Models, Link Routing & Curated Discovery Catalog

**Files:**
- Modify: `lib/models/models.dart`
- Modify: `lib/core/config.dart`
- Modify: `lib/core/wiki_links.dart`
- Modify: `lib/core/sections.dart`
- Test: `test/wiki_links_test.dart` (replacing/expanding `test/widget_test.dart` unit group)

**Interfaces:**
- Produces in `lib/models/models.dart`:
  - `enum WikiSite { vanipedia, vanisource, vaniquotes, vanimedia }` with `id`, `label`, `baseUrl`, `apiUrl`, `mainPageTitle`, `static WikiSite? fromHost(String host)`, `static WikiSite fromId(String id)`
  - `class WikiPageRef` (`site`, `title`, `encode()`, `static WikiPageRef decode(String raw)`, equality/hashCode)
  - `class WikiSection` (`level`, `line`, `anchor`)
  - `class AudioTrack` (`id`, `title`, `url`, `isWikiFile`, `WikiPageRef? sourcePage`, `toJson()`, `fromJson()`)
  - `class WikiPage` (`ref`, `title`, `html`, `sections`, `audioTracks`, `subcategories`, `categoryMembers`, `categoryContinue`, `isOfflineCopy`)
  - `class SearchHit` (`ref`, `snippet`, `isCategory`)
- Produces in `lib/core/wiki_links.dart`:
  - `WikiLinks.isDirectAudio(Uri uri)`
  - `WikiLinks.audioFileTitleFromUri(Uri uri, {WikiSite defaultSite})`
  - `WikiLinks.pageRefFromUri(Uri uri, {WikiSite defaultSite})`
  - `WikiLinks.isYouTube(Uri uri)`
- Produces in `lib/core/sections.dart`:
  - `class DiscoveryTopic` (`label`, `subtitle`, `target`, `icon`, `fallbackSearch`)
  - `kGodTopics`, `kListenTopics`, `kSectionGroups`, `kSisterPortals`, `kExternalLinks`

- [ ] **Step 1: Write failing unit tests in `test/wiki_links_test.dart`**

Cover:
- `WikiPageRef.decode` handles both `"vanisource|Bhagavad-gita As It Is"` and legacy `"Main Page"` (decodes to `WikiSite.vanipedia`).
- `WikiLinks.pageRefFromUri` resolves `vanipedia.org`, `vanisource.org`, `vaniquotes.org`, `vanimedia.org` (including `www.` hosts), relative `/wiki/...` against `defaultSite`, and ignores `Special:` / `action=edit` / external domains.
- `WikiLinks.isDirectAudio` returns `true` for `https://cdn.example.org/talk.MP3` and `false` for `https://vanimedia.org/wiki/File:Lecture.mp3`.
- `WikiLinks.audioFileTitleFromUri` returns `"File:Lecture.mp3"` for `/wiki/File:Lecture.mp3` and `null` for non-audio `File:Photo.jpg`.

- [ ] **Step 2: Run `flutter test test/wiki_links_test.dart` to verify it fails**

- [ ] **Step 3: Implement `lib/models/models.dart`, `lib/core/config.dart`, `lib/core/wiki_links.dart`, and `lib/core/sections.dart`**

Update `kGodTopics` (*Who Is God / Kṛṣṇa?*, *Bhagavad-gītā*, *Prayers & Chanting*, *Understanding Life & Soul*), `kListenTopics` (*Audio Recordings*, *Lectures*, *Morning Walks*, *Conversations*, *Bhagavad-gītā Classes*, *Prayers & Kīrtan*), `kSisterPortals` (Vaniquotes, Vanisource, Vanimedia `WikiPageRef`), and keep `kSectionGroups` & `kExternalLinks` (YouTube, Telegram).

- [ ] **Step 4: Run `flutter test test/wiki_links_test.dart` → PASS**

---

### Task 3: Multi-Wiki `WikiApi` & Offline `PageCache` (Categories + Audio Extraction)

**Files:**
- Modify: `lib/services/page_cache.dart`
- Modify: `lib/services/wiki_api.dart`
- Test: `test/wiki_api_test.dart`

**Interfaces:**
- Consumes: `WikiSite`, `WikiPageRef`, `WikiSection`, `AudioTrack`, `WikiPage`, `SearchHit`, `WikiLinks`
- Produces:
  - `PageCache.read(WikiPageRef ref)`, `write(WikiPage page)`, `clear()`
  - `WikiApi.fetchPage(WikiPageRef ref, {bool forceRefresh = false}) -> Future<WikiPage>`
  - `WikiApi.fetchCategoryMore(WikiPageRef ref, String cmcontinue) -> Future<({List<String> subcategories, List<String> members, String? nextContinue})>`
  - `WikiApi.resolveAudioFileUrl(WikiSite site, String fileTitle) -> Future<String>`
  - `WikiApi.fetchAudioLibrary() -> Future<List<AudioTrack>>`
  - `WikiApi.search(String query, SearchScope scope, {WikiSite site = WikiSite.vanipedia}) -> Future<List<SearchHit>>`

- [ ] **Step 1: Write failing tests in `test/wiki_api_test.dart` using `http.MockClient`**

Cover:
- `fetchPage` parses `sections` and extracts both direct `<audio><source src="...mp3">` / `<a href="...mp3">` and `/wiki/File:Talk.mp3` tracks (`isWikiFile: true`).
- `fetchPage` for `Category:Krsna Is God` on `vaniquotes` fetches both `action=parse` and `list=categorymembers`, populating `subcategories`, `categoryMembers`, and `categoryContinue`.
- `resolveAudioFileUrl` extracts `query.pages[0].imageinfo[0].url` and throws `WikiException` if missing.
- `fetchAudioLibrary` parses `vanimedia` `list=allimages` audio items into `AudioTrack` list.
- `fetchPage` falls back to stale `PageCache` copy (`isOfflineCopy: true`) when HTTP fails (using injectable `PageCache` or temp dir).

- [ ] **Step 2: Run `flutter test test/wiki_api_test.dart` to verify it fails**

- [ ] **Step 3: Implement updated `lib/services/page_cache.dart` and `lib/services/wiki_api.dart`**

- [ ] **Step 4: Run `flutter test test/wiki_api_test.dart` → PASS**

---

### Task 4: State Controllers (`LibraryController` Backwards Compat + `AudioController`)

**Files:**
- Modify: `lib/state/library_controller.dart`
- Create: `lib/state/audio_controller.dart`
- Test: `test/controllers_test.dart`

**Interfaces:**
- Consumes: `WikiPageRef`, `AudioTrack`, `WikiApi`
- Produces:
  - `LibraryController`: `List<WikiPageRef> get bookmarks`, `List<WikiPageRef> get history`, `bool isBookmarked(WikiPageRef)`, `toggleBookmark(WikiPageRef)`, `addHistory(WikiPageRef)`, `clearHistory()`
  - `AudioController`: `AudioTrack? currentTrack`, `List<AudioTrack> queue`, `int currentIndex`, `List<AudioTrack> recentTracks`, `double speed`, `bool isPlaying`, `bool isBuffering`, `Duration position`, `Duration duration`, `String? error`, `playTrack(AudioTrack, {List<AudioTrack>? queue})`, `togglePlayPause()`, `seek(Duration)`, `skipNext()`, `skipPrevious()`, `setSpeed(double)`, `stop()`

- [ ] **Step 1: Write failing unit tests in `test/controllers_test.dart`**

Cover:
- `LibraryController` reads legacy `SharedPreferences` string list `["Main Page", "vanisource|Bg. 2.13"]`, deduplicates history, caps at 100, toggles bookmarks cleanly.
- `AudioController` (with an injectable `AudioPlayerAdapter` interface so unit tests run cleanly without platform channels!) updates `currentTrack`, `queue`, `recentTracks` persistence in `SharedPreferences`, resolves `isWikiFile` tracks via `WikiApi.resolveAudioFileUrl` before playing, cycles speed, and surfaces readable error state when loading fails.

- [ ] **Step 2: Run `flutter test test/controllers_test.dart` to verify it fails**

- [ ] **Step 3: Implement `lib/state/library_controller.dart` and `lib/state/audio_controller.dart`**

- [ ] **Step 4: Run `flutter test test/controllers_test.dart` → PASS**

---

### Task 5: Persistent Audio UI (`MiniAudioBar`, `AudioSheet`, `ListenScreen`)

**Files:**
- Create: `lib/widgets/mini_audio_bar.dart`
- Modify: `lib/widgets/audio_sheet.dart`
- Create: `lib/screens/listen_screen.dart`

**Interfaces:**
- Consumes: `AudioController`, `WikiApi`, `kListenTopics`, `openWikiPage`
- Produces: `MiniAudioBar`, `AudioSheet.show(BuildContext)`, `ListenScreen`

- [ ] **Step 1: Build `lib/widgets/mini_audio_bar.dart` and refactor `lib/widgets/audio_sheet.dart`**

`MiniAudioBar` displays only when `audio.currentTrack != null`; shows track icon, title, subtitle/status, play/pause button, close/stop button, linear progress indicator, and opens `AudioSheet.show(context)` on tap. `AudioSheet` watches `AudioController` for scrubber, ±10s, prev/next, speed chip (`0.85x`, `1.0x`, `1.25x`, `1.5x`), queue list, and *"Open source page"* button when `sourcePage != null`.

- [ ] **Step 2: Implement `lib/screens/listen_screen.dart`**

Sections:
- *Listen by Collection* grid (`kListenTopics`)
- *Recently Played* horizontal/compact list (when `audio.recentTracks.isNotEmpty`)
- *Featured Lectures & Audio* fetched via `WikiApi.fetchAudioLibrary()` with pull-to-refresh, inline play/queue tap, and loading/error retry UI.

---

### Task 6: Explore, Multi-Wiki Page Reader, Search, Library, Settings & App Wiring

**Files:**
- Create: `lib/screens/explore_screen.dart`
- Modify: `lib/screens/home_screen.dart` (re-export `ExploreScreen` or keep clean compatibility)
- Modify: `lib/screens/home_shell.dart`
- Modify: `lib/screens/page_screen.dart`
- Modify: `lib/screens/search_screen.dart`
- Modify: `lib/screens/library_screen.dart`
- Modify: `lib/screens/settings_screen.dart`
- Modify: `lib/app.dart`
- Modify: `lib/main.dart`

**Interfaces:**
- Produces: `openWikiPage(BuildContext context, WikiPageRef ref, {String? fallbackSearch})`, 5-tab `HomeShell` (`Explore`, `Listen`, `Search`, `Library`, `Settings`), full `VanipediaApp`.

- [ ] **Step 1: Update `lib/screens/page_screen.dart`**

Support `WikiPageRef`, optional `fallbackSearch` (if `Page not found`, fetch `WikiApi.search(fallbackSearch, SearchScope.text, site: ref.site)` and show selectable fallback results in-page), site badge pill, *Listen (N)* chip, Table of Contents modal bottom sheet, quick Text/Theme adjustment sheet, Category subcategories chips + member pages list + *Load more* pagination, mobile-friendly table/blockquote/heading CSS, and docked `MiniAudioBar`.

- [ ] **Step 2: Build `lib/screens/explore_screen.dart` and update `lib/screens/home_shell.dart`**

- `ExploreScreen`: Branded lotus hero banner (`assets/images/vanipedia_lotus.png`), *Continue listening* + *Continue reading* cards, *Know About God & Kṛṣṇa* curated cards (`kGodTopics`), *Explore Vanipedia* (`kSectionGroups`), *Sister Portals* (`kSisterPortals` opening in-app), and *Community* (`kExternalLinks` opening externally).
- `HomeShell`: 5 destinations (`Explore`, `Listen`, `Search`, `Library`, `Settings`) with `MiniAudioBar` docked directly above `NavigationBar`.

- [ ] **Step 3: Update `lib/screens/search_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/settings_screen.dart`**

- `SearchScreen`: Wiki source filter chips (`Vanipedia`, `Vanisource`, `Vaniquotes`, `Vanimedia`), scope chips (*Text*, *Page titles*, *Categories*), starter topic chips (*Krishna is God*, *Bhagavad-gita*, *Prayers*, *Meditation*, *Karma*, *Soul*).
- `LibraryScreen`: 3 tabs (*Bookmarks*, *History*, *Audio*) using `WikiPageRef` and `AudioController.recentTracks`.
- `SettingsScreen`: Appearance mode chips, live reading size preview, offline cache clear, lotus header & Vanipedia links.

- [ ] **Step 4: Wire `lib/main.dart` and `lib/app.dart` with `AudioController` and updated `AppThemes`**

---

### Task 7: Widget Tests, README Update, Analysis & Android Build Check

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `README.md`

- [ ] **Step 1: Write widget & integration smoke tests in `test/widget_test.dart`**

Cover:
- `VanipediaApp` renders `HomeShell` with all 5 navigation tabs (`Explore`, `Listen`, `Search`, `Library`, `Settings`).
- Switching tabs navigates to `ListenScreen`, `SearchScreen`, `LibraryScreen`, `SettingsScreen`.
- `SettingsScreen` theme chip switches `SettingsController` to Sepia and updates `MaterialApp` scaffold color.
- `MiniAudioBar` appears when `AudioController` has a `currentTrack` and hides when stopped.

- [ ] **Step 2: Run full analysis and test suite**

Run:
`/Users/squareinfosoft/Documents/flutter/bin/flutter analyze`
`/Users/squareinfosoft/Documents/flutter/bin/flutter test`
Expected: 0 analyzer issues, all tests PASS.

- [ ] **Step 3: Verify Android APK debug build (`flutter build apk --debug`)**

Run `/Users/squareinfosoft/Documents/flutter/bin/flutter build apk --debug` so the user can immediately run on their Android device without any `AndroidManifest.xml` or Gradle errors.

- [ ] **Step 4: Update `README.md` with accurate features, structure, and setup instructions**
