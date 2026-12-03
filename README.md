# Vanipedia App (unofficial, Flutter)

A mobile app for exploring [vanipedia.org](https://vanipedia.org), listening to Śrīla Prabhupāda's lectures, and learning about God (Kṛṣṇa)—built on the MediaWiki Action API (`/w/api.php`) with zero scraping.

## Features
- **Explore ("Know About God & Kṛṣṇa"):** Curated discovery cards (*Who Is God / Kṛṣṇa?*, *Bhagavad-gītā*, *Prayers & Chanting*, *Themes of Vedic Wisdom*), all site sections (*His Teachings*, *Srila Prabhupada*, *Thematic Compilations*, *Languages & About*), *Continue reading*, and *Continue listening*.
- **Listen Hub & Persistent Mini-Player:** Browse lecture collections (*Audio Recordings*, *Vanimedia Audio*, *Lectures*, *Morning Walks*, *Conversations*), play featured lectures fetched from Vanimedia/Vanipedia, control playback speed (`0.85x`–`1.5x`), scrub/skip ±10s, and manage queues across tabs.
- **Multi-Wiki In-App Reader:** Opens `vanipedia.org`, `vanisource.org`, `vaniquotes.org`, and `vanimedia.org` pages natively with Table of Contents, Category subcategories & member pagination, audio link detection (`File:*.mp3` and direct streams), and fallback search on missing pages.
- **Multi-Wiki Search & Library:** Search across any of the 4 wikis (*Text*, *Page titles*, *Categories*) with starter topic chips; save Bookmarks, Reading History, and Recently Played Audio.
- **Sacred Lotus & Saffron Theme + App Icon:** Custom Light (*Ivory Parchment*), Sepia (*Palm-Leaf Manuscript*), Dark (*Evening Ārati*), and System themes, adjustable text scaling (`80%`–`180%`), and a custom lotus app icon configured via `flutter_launcher_icons`.
- **Offline Cache:** 24-hour disk cache keyed by wiki site + title with stale-copy fallback when offline.

## Setup
1. Install Flutter 3.22+ (Dart 3.3+).
2. Set a real contact e-mail in `lib/core/config.dart` (`userAgent`) before publishing.
3. Run:
   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   flutter test
   flutter run
   ```

## Project structure
```text
lib/
  main.dart, app.dart, theme.dart
  core/       config, section/discovery catalog, multi-wiki link helpers
  models/     WikiSite, WikiPageRef, WikiSection, AudioTrack, WikiPage, SearchHit
  services/   wiki_api (MediaWiki API), page_cache (offline)
  state/      settings, library (bookmarks/history), audio player controllers
  screens/    explore, listen, search, library, settings, page reader, home shell
  widgets/    mini_audio_bar, audio_sheet
```

## Permission
Get written permission from the Vanipedia team (and respect BBT copyrights) before publishing to app stores.
