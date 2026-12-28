# LumenShelf

A **clean-room, offline-first cross-platform novel, ebook, comic & read-aloud reader** built from scratch in **Flutter** for **Android, iOS, Windows, and Web**.

> LumenShelf is an independent original implementation with its own branding, artwork, sample stories, architecture, and source code—designed for users who want offline web-novel/EPUB reading, local text-to-speech narration, translation, and vocabulary study on every device without an account or paywall.

## Features

- **Offline-First Library & Books Shelf**:
  - Separate **Library** (web novels & serials) and **Books** (imported EPUB, TXT, PDF & CBZ comics) shelves.
  - Folders, status filters (*Reading / Planned / Finished / Paused*), search, grid/list toggle, custom shelf reordering, and automatic **series stacking** into a single tile.
  - **Re-import preservation** keeps your current chapter, page, and highlights.
  - **OPDS catalog connector** for Calibre, Komga, Kavita, and public Atom feeds.
- **Web Novel URL Importer**:
  - Built-in HTML adapters for Royal Road, Scribble Hub, Archive of Our Own, NovelFull, Project Gutenberg, and a generic chapter/article extractor.
  - Built-in **Public Classics** shelf for immediate offline reading.
- **Customizable Distraction-Free Reader**:
  - Themes: **Light**, **Sepia**, **Dark**, **Black AMOLED**, **E-ink high-contrast mode**, and **Custom Mix** presets.
  - Modes: **Continuous Scroll**, **Paginated Slide**, **Simulated Paper Curl**, **Auto-Turn** (pace-based), and **RSVP Speed Read**.
  - Font family, size, line spacing, side & top/bottom margins, left/justify alignment, and **RTL support**.
  - **Tap any paragraph** for **4-color highlights & margin notes**, instant **dictionary lookup** (offline + Free Dictionary API), **translation**, or **Read from Here (TTS)**.
  - **Story Recap (Spoiler-Free)**: Recap, People & Places, and Q&A strictly scoped to chapters you have already reached (`<= currentChapterIndex`).
- **Listen (Offline TTS Studio)**:
  - Native platform TTS via `flutter_tts` with live paragraph highlighting.
  - Adjustable speed (`0.75×–2.0×`), paragraph pause delay, auto-advance across chapters, voice profiles, **ambient soundscape selector** (*Rain / Fireplace / Soft Piano*), and **pause-aware sleep timer (up to 12h)**.
  - **Term / Pronunciation Replacement** rules with `.txt` import (`word=replacement`).
- **Vocabulary Studio & Reading Circles**:
  - Save words from any chapter and practice with a built-in **quiz mini-game** with mastery tracking.
  - **Reading Circles** with shared milestones and **spoiler-folded notes** past your current chapter.
- **Stats, Tiers & Portable Backups**:
  - Reading streak, hours, words, recent daily bar chart, **9×9 Reader Tier progression**, **55 Achievement badges**, **Year Reader Card**, and removed-title restore history.
  - Scoped JSON Backup & Restore (**All**, **Novels Only**, **Books Only**) with **Merge vs Replace Scope** so restoring a books-only backup never wipes web novels.

## Cross-Platform Compatibility

| Platform | Status | Command |
|----------|--------|---------|
| **Android** | Verified build | `flutter build apk` / `flutter build appbundle` |
| **iOS** | Full Flutter project & audio background config | `flutter build ios` (requires macOS + Xcode) |
| **Windows** | Full Flutter project & Win32 runner (`LumenShelf`) | `flutter build windows` (requires Windows + Visual Studio) |
| **Web** | Verified build & browser preview | `flutter build web` |

> **Note on Web CORS**: Direct web-novel URL scraping and third-party OPDS fetching in browsers are subject to remote site CORS policies. Native **Android**, **iOS**, and **Windows** builds fetch URLs directly without CORS restrictions.

## Development & Verification

```bash
flutter pub get
flutter analyze
flutter test
flutter build web
flutter build apk --debug
```
