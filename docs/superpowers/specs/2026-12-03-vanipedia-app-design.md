# Vanipedia Mobile App — Design Specification

**Date:** 2026-12-03  
**Project:** `vanipedia_app` (`/Users/squareinfosoft/StudioProjects/vanipedia_app`)  
**Selected Approach:** Approach A — Guided Discovery, Persistent Audio Player & Multi-Wiki In-App Reader

---

## 1. Intent & Why
Build a welcoming, cohesive mobile app around [vanipedia.org](https://vanipedia.org) for people who want to **explore Śrīla Prabhupāda's teachings, listen to lectures and audio recordings, and learn about God (Kṛṣṇa)**—with a unified spiritual theme and custom app icon.

The existing codebase in `lib/` provides a solid MediaWiki Action API (`/w/api.php`) foundation (Home menu grid, HTML page reader, Search, Bookmarks/History, 24h offline cache, Light/Dark/Sepia themes, and a modal `AudioSheet`). However, it currently behaves like a generic wiki viewer: closing the audio bottom sheet kills lecture playback, links to Vanisource/Vaniquotes/Vanimedia eject users to an external browser, there is no guided entry point for seekers exploring topics about God, and there is no custom branding, polished theme, or app icon.

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
1. **Guided Exploration ("Know About God"):** Surface curated, beginner-friendly topics (Who is God / Kṛṣṇa, Bhagavad-gītā, Prayers, Śrīla Prabhupāda, Purpose of Life, Meditation & Mantra) alongside all existing Vanipedia sections.
2. **First-Class Lecture Listening:** Replace the ephemeral modal `AudioSheet` with a persistent app-wide audio player, docked mini-player bar, playback speed controls, track queue extracted from wiki pages, and a dedicated **Listen** hub.
3. **Seamless Multi-Wiki Reading:** Support `vanipedia.org`, `vanisource.org`, `vaniquotes.org`, and `vanimedia.org` natively via their MediaWiki Action APIs so tapping lecture transcripts, verses, or quotes stays inside the app.
4. **Cohesive Theme & App Icon:** Craft a sacred-lotus & warm saffron/sandalwood/maroon/ivory design system across Light, Dark, and Sepia modes, plus a custom lotus app icon configured for Android & iOS via `flutter_launcher_icons`.
5. **Offline & Accessibility Friendly:** Preserve 24h offline caching with stale fallback, adjustable font scaling, in-page Table of Contents, and quick reader typography/theme controls.

### Non-Goals
- **No Web Scraping / Custom Backend:** All content continues to come directly from the official MediaWiki `/w/api.php` endpoints.
- **No User Accounts / Wiki Editing / In-App Donations:** Login, editing wiki pages, and in-app payment flows remain external links.
- **No Semantic MediaWiki (`action=ask`) Search in v1:** English/Sanskrit synonym and verse-line SMW queries require property names from the Vanipedia team and remain future work.
- **No OS Lock-Screen Media Service (`audio_service`) Required in v1:** Background OS media-session integration is left as an optional enhancement unless added cleanly without breaking platform setup; in-app persistent playback across all tabs and pages is required.

### Anti-Goals
- Do not break existing `WikiApi`, `PageCache`, `LibraryController`, or `SettingsController` behaviors (including backwards compatibility with previously saved bookmark/history strings).
- Do not put tiny unreadable text inside the app icon.
- Do not fail silently on missing curated pages—every discovery link must gracefully recover or offer a search fallback.

---

## 3. Constraints & Environment
- **Framework:** Flutter (`sdk: '>=3.3.0 <4.0.0'`), using `provider`, `http`, `shared_preferences`, `path_provider`, `just_audio`, `html`, `flutter_widget_from_html_core`, `url_launcher`.
- **Platform Folders:** Currently only `lib/`, `test/`, `pubspec.yaml`, and `README.md` exist in the repository (`android/` and `ios/` have not been generated yet, and `flutter` is not installed on `PATH` in this workspace environment).
  - **Builder responsibility:** Create all Dart code, tests, assets (`assets/icon/`, `assets/images/`), `pubspec.yaml` asset & `flutter_launcher_icons` configuration, and exact setup/manifest instructions in `README.md` (and/or helper setup docs) so running `flutter create .`, `flutter pub get`, `dart run flutter_launcher_icons`, and `flutter test` works immediately once Flutter is available.
- **API Etiquette:** Update `AppConfig.userAgent` cleanly (keep configurable contact placeholder clearly documented, without fabricating a real third-party email).

---

## 4. Approaches Considered

| Approach | Summary | Trade-offs | Decision |
|---|---|---|---|
| **A. Guided Discovery + Persistent Audio + Multi-Wiki Reader** | Redesign Home around exploring God & teachings; add a dedicated Listen hub + app-wide `AudioController` & mini-player; support all 4 Vanipedia MediaWiki hosts in-app; build sacred-lotus Light/Dark/Sepia theme + custom app icon. | More state & multi-host routing work, but solves the core user need (exploring & listening continuously) natively with zero scraping. | **Selected** |
| **B. Theme + Icon Polish Only** | Restyle `theme.dart`, add a few God/Kṛṣṇa links to `sections.dart`, and generate an app icon while leaving `AudioSheet` and external sister-site links unchanged. | Fast, but closing the bottom sheet still kills lecture playback and tapping Vanisource/Vaniquotes links kicks users out to a browser. | Rejected |
| **C. WebView Wrapper** | Embed `vanipedia.org` in a WebView with a themed shell and icon. | Exposes desktop wiki clutter, loses native Sepia mode, text scaling, offline cache, and discards the existing MediaWiki API layer. | Rejected |

---

## 5. Architecture & Feature Design

### 5.1 Multi-Wiki Core (`WikiSite` & `WikiRef`)
All four sister projects share MediaWiki's `/w/api.php`:
- `WikiSite.vanipedia` → `https://vanipedia.org`
- `WikiSite.vanisource` → `https://vanisource.org`
- `WikiSite.vaniquotes` → `https://vaniquotes.org`
- `WikiSite.vanimedia` → `https://vanimedia.org`

Introduce a `WikiPageRef(site, title)` model (with `encode()` / `decode()` string helpers):
- **Backwards compatibility:** Plain stored strings without a site prefix (from earlier installs of `LibraryController`) decode as `WikiSite.vanipedia`.
- **Link routing (`WikiLinks`):**
  - **Direct audio URLs** (`.mp3`, `.m4a`, `.ogg`, `.wav`, `.aac` that are *not* `/wiki/File:...` wiki description pages) → play via `AudioController` and open/expand player.
  - **MediaWiki `File:` audio pages** (`/wiki/File:*.mp3`, `.m4a`, `.ogg`, `.wav`, `.aac`) → resolved via `WikiApi.resolveAudioFileUrl(...)` (`action=query&titles=File:...&prop=imageinfo&iiprop=url`) before playing in `AudioController` (builder call: prevents treating HTML `File:` wiki pages as raw audio streams).
  - Internal `/wiki/...` or `/w/index.php?title=...` links on any of the 4 `WikiSite` hosts (including `www.` variants) → resolve to `WikiPageRef(site, title)` and push `PageScreen` in-app.
  - Relative `/wiki/...` links inside a `PageScreen` resolve against that page's own `WikiSite` base URL (not hardcoded to `vanipedia.org`).
  - YouTube, Telegram, Donate, Contact, and `Special:` / `action=edit` links → open externally via `openExternal`.

### 5.2 MediaWiki API & Offline Cache (`WikiApi` & `PageCache`)
- `WikiApi.fetchPage(WikiPageRef ref, {bool forceRefresh = false})`:
  - Calls `<site.apiUrl>?action=parse&page=<title>&prop=text|sections|displaytitle&redirects=1&disableeditsection=1&disablelimitreport=1&disabletoc=1`.
  - **Category support (builder call):** Whenever `ref.title.startsWith('Category:')` (for `SearchScope.categories`, `Category:Srila Prabhupada in the Media`, `vaniquotes:Category:Krsna Is God`, etc.), `fetchPage` also fetches `action=query&list=categorymembers&cmtitle=<title>&cmlimit=100&cmprop=title|type` (with `cmcontinue` pagination exposed via `fetchCategoryMore`) so `WikiPage` includes `subcategories` and `categoryMembers`, and category pages are never blank.
  - Extracts:
    - `html`
    - `resolvedTitle`
    - `sections`: list of `{level, line, anchor}` for the in-app Table of Contents
    - `audioTracks`: list of `AudioTrack(url, title, isWikiFile)` extracted from `<audio><source src="..."></audio>` tags and `<a href="...">` links matching direct audio extensions or `File:*.mp3|m4a|ogg|wav|aac` (resolved via `imageinfo` on demand when tapped/queued).
  - Caches HTML + extracted metadata (including category members/subcategories) per `(site.id, title)` in `PageCache` (24h fresh, stale copy fallback when offline).
- `WikiApi.fetchAudioLibrary(WikiSite site)` (builder call):
  - Queries `vanimedia.org` (`action=query&list=allimages&aimime=audio/mpeg|audio/ogg|audio/mp4&ailimit=30`) in addition to parsing `vanipedia:Śrīla Prabhupāda's Audio Recordings` and `vanimedia:Audio` so `ListenScreen` always has directly playable audio streams as well as browsable lecture index pages.
- `WikiApi.search(String query, SearchScope scope, {WikiSite site = WikiSite.vanipedia})`:
  - Searches the selected wiki (`Vanipedia`, `Vanisource`, `Vaniquotes`, `Vanimedia`) across *Page titles* (`prefixsearch`), *Text* (`search`), or *Categories* (`allcategories`).

### 5.3 App Navigation (`HomeShell`)
5-tab Material 3 `NavigationBar`:
1. **Explore** (`ExploreScreen`, replacing `HomeScreen`) — Discover God, Bhagavad-gītā, Prabhupāda, Compilations, and Sister Portals.
2. **Listen** (`ListenScreen`) — Lectures, Audio Recordings, Morning Walks, Conversations, Prayers, and playable tracks.
3. **Search** (`SearchScreen`) — Multi-wiki search with starter topic chips.
4. **Library** (`LibraryScreen`) — Bookmarks, Reading History, and Recently Played Audio.
5. **Settings** (`SettingsScreen`) — Theme (System / Light / Dark / Sepia), Text size, Offline cache, About & Links.

A persistent **`MiniAudioBar`** sits directly above the `NavigationBar` in `HomeShell` (and at the bottom of `PageScreen`) whenever `AudioController.currentTrack != null`, showing track title, play/pause toggle, thin progress bar, and tap-to-open the full `AudioSheet`.

### 5.4 Explore Tab (`ExploreScreen`)
- **Branded Lotus Header:** Subtle hero card with Vanipedia lotus emblem (`assets/images/vanipedia_lotus.png`), title *"Vanipedia"*, and subtitle *"Explore Vedic wisdom, listen to lectures & know about God"*.
- **Continue Cards:**
  - *Continue listening* (if `AudioController` has a recent track) → one-tap resume or open player.
  - *Continue reading* (if `LibraryController.history` is non-empty) → reopen last page.
- **Know About God (Curated Discovery Rail/Grid):**
  High-clarity cards for seekers, each mapped to a `WikiPageRef` (with a fallback search query if a page isn't found):
  - *Who Is God / Kṛṣṇa?* (`vaniquotes`: `Category:Krsna Is God`, fallback search `Krishna is God`)
  - *Bhagavad-gītā* (`vanisource`: `Bhagavad-gita As It Is` / `vanipedia`: `Śrīla Prabhupāda's Books`)
  - *Prayers & Chanting* (`vanipedia`: `Prayers`, fallback search `Prayers` / `Hare Krishna`)
  - *Understanding Life & Soul* (`vanipedia`: `Compilation: Themes`)
- **All Vanipedia Sections (`kSectionGroups`)**: Keep all 4 structured groups (*His Teachings*, *Srila Prabhupada*, *Thematic Compilations*, *Languages & About*).
- **Sister Portals & Community:**
  - *Vaniquotes*, *Vanisource*, *Vanimedia* open their `Main Page` **in-app** (`WikiSite.*.mainPage`).
  - *YouTube – Vanimedia Prabhupada* and *Telegram – FlowerGarland* open externally.

### 5.5 Listen Tab & Persistent Audio (`ListenScreen`, `AudioController`, `AudioSheet`)
- **`AudioController` (`ChangeNotifier`, injected in `main.dart`):**
  - Wraps a single long-lived `just_audio.AudioPlayer`.
  - Manages `currentTrack`, `queue` (`List<AudioTrack>`), `currentIndex`, `speed` (`0.85`, `1.0`, `1.25`, `1.5`), `position`, `duration`, `isPlaying`, `isBuffering`, `error`.
  - Saves recent audio tracks (up to 25) and last-played track metadata in `SharedPreferences` so *Continue listening* persists across restarts.
  - Exposes `playTrack(AudioTrack)`, `playQueue(List<AudioTrack>, {int startIndex = 0})`, `togglePlayPause()`, `seek(Duration)`, `skipNext()`, `skipPrevious()`, `setSpeed(double)`, `stop()`.
- **`ListenScreen`:**
  - Quick-browse cards for audio-rich sections (*Audio Recordings*, *Lectures*, *Morning Walks*, *Conversations*, *Bhagavad-gītā Classes*, *Prayers & Kīrtan*).
  - **Featured Audio / Playable Tracks:** Calls `WikiApi.fetchAudioLibrary` (combining `vanimedia.org` audio files via `list=allimages` and audio links extracted from `vanipedia:Śrīla Prabhupāda's Audio Recordings` / `vanimedia:Audio`, resolving `File:` entries via `imageinfo`) so users see directly playable lecture tracks right away—plus a *Recently Played* section.
- **`AudioSheet`:**
  - Refactored to consume `context.watch<AudioController>()` instead of owning a private `AudioPlayer`.
  - Shows track title, source page link (*"Open source page"* if available), scrubber + timestamps, previous / -10s / play-pause / +10s / next controls, playback speed selector chip, and expandable up-next queue.

### 5.6 Page Reader (`PageScreen`)
- **AppBar:** Page title, subtle site pill when viewing a sister wiki (`Vanisource`, `Vaniquotes`, `Vanimedia`), **Listen (`N`)** pill button if `page.audioTracks.isNotEmpty` (plays/queues tracks on the page), **Table of Contents** button (when `page.sections.isNotEmpty`), **Text/Theme** quick-adjust button (font slider + Light/Dark/Sepia toggle in a modal sheet), **Bookmark** toggle, and menu (*Refresh*, *Open in browser*).
- **HTML & Category Rendering:**
  - Clean mobile CSS rules via `customStylesBuilder` for blockquotes, tables, headings, links, and hiding MediaWiki noise (`mw-editsection`, `printfooter`, `catlinks`, `toc`).
  - For `Category:` pages, render `subcategories` as tappable chips and `categoryMembers` as a scrollable list (with a *Load more* button if `cmcontinue` is present) beneath any category intro text.
  - `Offline copy` banner when serving stale cache offline.
  - Persistent `MiniAudioBar` docked at the bottom when audio is active.

### 5.7 Visual Theme (`AppThemes`) & App Icon
- **Brand Palette ("Sacred Lotus & Saffron"):**
  - Primary: Temple Saffron `#C25922`
  - Secondary: Deep Maroon / Kumkum `#7A2E28`
  - Tertiary / Accent: Sandalwood Gold `#D49B38`
  - **Light ("Ivory Parchment"):** Background `#FBF7F0`, Surface `#FFFFFF`, Container `#F4E7D4`, Text `#241B14`.
  - **Sepia ("Palm-Leaf Manuscript"):** Background `#F3E8D2`, Surface `#F8EFE0`, Container `#E7D6B8`, Text `#3A2B1C`.
  - **Dark ("Evening Ārati"):** Background `#161210`, Surface `#211A16`, Container `#2E241E`, Primary `#F09A56`, Text `#F2E8DC`.
- **UI Polish:** Custom `CardThemeData` (16px radius, subtle hairline border, zero harsh shadows), `AppBarTheme` (surface-matched, clean typography), `NavigationBarThemeData` (soft saffron indicator pill), `ChipThemeData`, and `SliderThemeData`.
- **App Icon & Brand Art:**
  - Generate `assets/icon/app_icon.png` (1024×1024 square icon: warm temple-saffron to deep-maroon radial background with a luminous golden-ivory stylized sacred lotus and subtle radiant aura—no small text) and `assets/icon/app_icon_foreground.png` (adaptive foreground on transparent/solid backdrop, or clean centered artwork with safe padding) plus `assets/images/vanipedia_lotus.png` for the Explore header & Settings/About.
  - Configure `flutter_launcher_icons` in `pubspec.yaml` for both Android (adaptive icon with `#7A2E28` background) and iOS (`remove_alpha_ios: true`).

---

## 6. Builder Decisions vs. Open Questions
The following details are settled as builder calls in this design:
- **5-tab `HomeShell`** (`Explore`, `Listen`, `Search`, `Library`, `Settings`) with docked `MiniAudioBar`.
- **In-app persistent `AudioController`** (no `audio_service` OS notification dependency in v1 so platform setup stays frictionless; documented as an optional upgrade).
- **Curated discovery links** backed by verified Vanipedia/Vaniquotes/Vanisource targets with automatic search fallback if a page redirect/title differs.
- **Exact file structure & test coverage:** Unit tests for `WikiPageRef` serialization, `WikiLinks` multi-host routing, `WikiApi` HTML audio/section extraction, `LibraryController` backwards compatibility, and widget smoke tests for theming & navigation.
