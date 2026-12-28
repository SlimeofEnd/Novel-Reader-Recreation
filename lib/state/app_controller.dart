import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/achievements_catalog.dart';
import '../data/seed_library.dart';
import '../models/novel.dart';
import '../models/reader_settings.dart';
import '../models/study_models.dart';
import '../services/file_importer.dart';
import '../services/opds_service.dart';
import '../services/storage_service.dart';
import '../services/story_companion_service.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';
import '../services/web_novel_importer.dart';

class ShelfItem {
  const ShelfItem({
    required this.primaryNovel,
    required this.seriesNovels,
    this.seriesTitle,
  });

  final Novel primaryNovel;
  final List<Novel> seriesNovels;
  final String? seriesTitle;

  bool get isStack => seriesNovels.length > 1;
}

class AppController extends ChangeNotifier {
  AppController({
    StorageService? storage,
    WebNovelImporter? webImporter,
    FileImporter? fileImporter,
    TranslationService? translator,
    OpdsService? opdsService,
    StoryCompanionService? companion,
    ArcTtsService? tts,
  })  : _storage = storage ?? StorageService(),
        _webImporter = webImporter ?? WebNovelImporter(),
        _fileImporter = fileImporter ?? FileImporter(),
        translator = translator ?? TranslationService(),
        opdsService = opdsService ?? OpdsService(),
        companion = companion ?? StoryCompanionService(),
        tts = tts ?? ArcTtsService() {
    this.tts.addListener(_onTtsChanged);
    this.tts.onChapterFinished = _advanceTtsToNextChapter;
  }

  final _uuid = const Uuid();
  final StorageService _storage;
  final WebNovelImporter _webImporter;
  final FileImporter _fileImporter;
  final TranslationService translator;
  final OpdsService opdsService;
  final StoryCompanionService companion;
  final ArcTtsService tts;

  bool initialized = false;
  NavTabId activeTab = NavTabId.library;

  List<Novel> novels = [];
  List<Novel> classicsCatalog = buildFreeClassicsCatalog();
  ReaderSettings settings = ReaderSettings();
  List<VocabWord> vocab = [];
  List<TermReplacement> termReplacements = [];
  List<ReadingSession> sessions = [];
  List<LampCircle> circles = buildSeedLampCircles();

  int ttsSessionsCount = 0;
  int importsCount = 0;

  // Live batch download state
  String? downloadingNovelId;
  int downloadDone = 0;
  int downloadTotal = 0;
  int downloadFailed = 0;
  String downloadStatus = '';
  bool _cancelDownloadRequested = false;

  bool get isDownloading => downloadingNovelId != null;

  double get downloadProgress =>
      downloadTotal <= 0 ? 0 : (downloadDone / downloadTotal).clamp(0.0, 1.0);

  void _onTtsChanged() => notifyListeners();

  Future<void> init() async {
    final snap = await _storage.load();
    if (snap != null) {
      novels = snap.novels;
      settings = snap.settings;
      vocab = snap.vocab;
      termReplacements = snap.termReplacements;
      sessions = snap.sessions;
      ttsSessionsCount = snap.ttsSessionsCount;
      importsCount = snap.importsCount;
    } else {
      novels = buildSeedLibrary();
      settings = ReaderSettings();
      vocab = buildSeedVocab();
      termReplacements = buildSeedTermReplacements();
      sessions = buildSeedSessions();
      await _persistAll();
    }

    _webImporter.corsProxyUrl = settings.corsProxyUrl;

    tts.updateConfig(
      newRate: settings.ttsRate,
      newPitch: settings.ttsPitch,
      voice: settings.ttsVoiceName,
      pauseMs: settings.ttsParagraphPauseMs,
      shouldAutoAdvance: settings.ttsAutoAdvance,
      replacements: termReplacements,
    );

    if (!settings.visibleTabs.contains(activeTab)) {
      activeTab = settings.visibleTabs.first;
    }

    initialized = true;
    notifyListeners();
  }

  Future<void> _persistAll() async {
    await Future.wait([
      _storage.saveNovels(novels),
      _storage.saveSettings(settings),
      _storage.saveVocab(vocab),
      _storage.saveTerms(termReplacements),
      _storage.saveSessions(sessions),
      _storage.saveCounters(ttsSessionsCount, importsCount),
    ]);
  }

  void setTab(NavTabId tab) {
    activeTab = tab;
    notifyListeners();
  }

  // ---- Library & Shelf Queries ----

  List<Novel> get activeWebNovels => novels
      .where((n) => !n.isRemoved && !n.isBook)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  List<Novel> get activeBooks => novels
      .where((n) => !n.isRemoved && n.isBook)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  List<Novel> get removedNovels =>
      novels.where((n) => n.isRemoved).toList()
        ..sort((a, b) => (b.removedAt ?? DateTime(2000))
            .compareTo(a.removedAt ?? DateTime(2000)));

  Novel? get continueReadingNovel {
    final active = novels.where((n) => !n.isRemoved && n.chapters.isNotEmpty).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) =>
        (b.lastReadAt ?? b.addedAt).compareTo(a.lastReadAt ?? a.addedAt));
    return active.first;
  }

  List<String> foldersFor({required bool books}) {
    final source = books ? activeBooks : activeWebNovels;
    final set = <String>{};
    for (final n in source) {
      if (n.folderName != null && n.folderName!.trim().isNotEmpty) {
        set.add(n.folderName!.trim());
      }
    }
    return set.toList()..sort();
  }

  /// Groups titles that share a [seriesName] into a single stacked tile.
  List<ShelfItem> stackSeries(List<Novel> source) {
    final items = <ShelfItem>[];
    final grouped = <String, List<Novel>>{};
    for (final n in source) {
      final s = n.seriesName?.trim();
      if (s != null && s.isNotEmpty) {
        grouped.putIfAbsent(s, () => []).add(n);
      } else {
        items.add(ShelfItem(primaryNovel: n, seriesNovels: [n]));
      }
    }
    for (final entry in grouped.entries) {
      final sorted = entry.value
        ..sort((a, b) => (a.seriesOrder ?? 999).compareTo(b.seriesOrder ?? 999));
      items.add(ShelfItem(
        primaryNovel: sorted.first,
        seriesNovels: sorted,
        seriesTitle: entry.key,
      ));
    }
    items.sort(
      (a, b) => a.primaryNovel.sortOrder.compareTo(b.primaryNovel.sortOrder),
    );
    return items;
  }

  Novel? findNovel(String id) {
    for (final n in novels) {
      if (n.id == id) return n;
    }
    return null;
  }

  void addClassicToLibrary(Novel template) {
    if (novels.any((n) => n.id == template.id && !n.isRemoved)) return;
    final existingRemoved = novels.where((n) => n.id == template.id).firstOrNull;
    if (existingRemoved != null) {
      existingRemoved.isRemoved = false;
      existingRemoved.removedAt = null;
    } else {
      final copy = Novel.fromJson(template.toJson());
      copy.addedAt = DateTime.now();
      copy.sortOrder = novels.length;
      novels.insert(0, copy);
    }
    importsCount++;
    _storage.saveNovels(novels);
    _storage.saveCounters(ttsSessionsCount, importsCount);
    notifyListeners();
  }

  Future<Novel> previewNovelFromUrl(String url, {int maxTocPages = 8}) {
    _webImporter.corsProxyUrl = settings.corsProxyUrl;
    return _webImporter.importFromUrl(url, maxTocPages: maxTocPages);
  }

  Future<Novel> addScrapedNovel(Novel novel) async {
    // Deduplicate by sourceUrl if already on shelf
    final existing = (novel.sourceUrl != null)
        ? novels
            .where((n) => !n.isRemoved && n.sourceUrl == novel.sourceUrl)
            .firstOrNull
        : null;
    if (existing != null) {
      existing.title = novel.title;
      existing.author = novel.author;
      existing.synopsis = novel.synopsis;
      if (novel.coverUrl != null) existing.coverUrl = novel.coverUrl;
      _mergeChapters(existing, novel.chapters);
      await _storage.saveNovels(novels);
      notifyListeners();
      return existing;
    }

    novel.sortOrder = 0;
    for (final n in novels) {
      n.sortOrder += 1;
    }
    novels.insert(0, novel);
    importsCount++;
    await _storage.saveNovels(novels);
    await _storage.saveCounters(ttsSessionsCount, importsCount);
    notifyListeners();
    return novel;
  }

  Future<Novel> importWebNovel(String url) async {
    final novel = await previewNovelFromUrl(url);
    return addScrapedNovel(novel);
  }

  Future<List<ScrapedSearchResult>> searchSource(CommunitySource source, String query) {
    _webImporter.corsProxyUrl = settings.corsProxyUrl;
    return _webImporter.searchSource(source, query);
  }

  /// Refreshes a web novel's Table of Contents and appends any new chapters without losing progress.
  Future<int> refreshNovelToc(String novelId) async {
    final existing = findNovel(novelId);
    if (existing == null || existing.sourceUrl == null || existing.sourceUrl!.isEmpty) {
      throw const ScraperException(ScraperErrorKind.invalidUrl, 'No online source URL linked to this title.');
    }
    final latest = await previewNovelFromUrl(existing.sourceUrl!, maxTocPages: 12);
    final added = _mergeChapters(existing, latest.chapters);
    if (latest.coverUrl != null) existing.coverUrl = latest.coverUrl;
    await _storage.saveNovels(novels);
    notifyListeners();
    return added;
  }

  int _mergeChapters(Novel target, List<Chapter> incoming) {
    final knownUrls = target.chapters
        .map((c) => c.sourceUrl)
        .whereType<String>()
        .toSet();
    final knownTitles = target.chapters
        .map((c) => c.title.trim().toLowerCase())
        .toSet();
    int added = 0;
    for (final ch in incoming) {
      final hasUrl = ch.sourceUrl != null && knownUrls.contains(ch.sourceUrl);
      final hasTitle = knownTitles.contains(ch.title.trim().toLowerCase());
      if (hasUrl || (ch.sourceUrl == null && hasTitle)) continue;
      target.chapters.add(Chapter(
        id: ch.id,
        index: target.chapters.length,
        title: ch.title,
        content: ch.content,
        sourceUrl: ch.sourceUrl,
        isDownloaded: ch.isDownloaded,
      ));
      added++;
    }
    return added;
  }

  /// Ensures chapter prose is available — streams online if missing, and optionally saves offline.
  Future<String> fetchRemoteChapter(
    String novelId,
    int chapterIndex, {
    bool? saveOffline,
  }) async {
    final n = findNovel(novelId);
    if (n == null || chapterIndex < 0 || chapterIndex >= n.chapters.length) {
      throw Exception('Chapter not found.');
    }
    final ch = n.chapters[chapterIndex];
    if (ch.sourceUrl == null || ch.sourceUrl!.isEmpty) {
      throw Exception('No source URL linked to this chapter.');
    }
    _webImporter.corsProxyUrl = settings.corsProxyUrl;
    final text = await _webImporter.fetchChapterContent(ch.sourceUrl!);
    ch.content = text;
    final shouldPersist = saveOffline ?? settings.autoCacheOnlineChapters;
    ch.isDownloaded = shouldPersist;
    if (shouldPersist) {
      await _storage.saveNovels(novels);
    }
    notifyListeners();
    return text;
  }

  /// Batch-downloads chapters sequentially with live progress updates and cancel support.
  Future<void> downloadBatch(
    String novelId, {
    int? maxCount,
    bool unreadOnly = false,
  }) async {
    if (isDownloading) return;
    final n = findNovel(novelId);
    if (n == null) return;

    final queue = n.chapters.where((ch) {
      if (ch.isDownloaded && ch.content.trim().isNotEmpty) return false;
      if (unreadOnly && ch.isRead) return false;
      return ch.sourceUrl != null && ch.sourceUrl!.isNotEmpty;
    }).toList();

    final targets = (maxCount != null && maxCount > 0)
        ? queue.take(maxCount).toList()
        : queue;
    if (targets.isEmpty) return;

    downloadingNovelId = novelId;
    downloadDone = 0;
    downloadTotal = targets.length;
    downloadFailed = 0;
    downloadStatus = 'Starting download…';
    _cancelDownloadRequested = false;
    notifyListeners();

    _webImporter.corsProxyUrl = settings.corsProxyUrl;

    for (final ch in targets) {
      if (_cancelDownloadRequested) {
        downloadStatus = 'Cancelled ($downloadDone saved)';
        break;
      }
      downloadStatus = 'Downloading Ch ${ch.index + 1}: ${ch.title}';
      notifyListeners();
      try {
        final text = await _webImporter.fetchChapterContent(ch.sourceUrl!);
        ch.content = text;
        ch.isDownloaded = true;
      } catch (_) {
        downloadFailed++;
      }
      downloadDone++;
      if (downloadDone % 3 == 0 || downloadDone == downloadTotal) {
        await _storage.saveNovels(novels);
      }
      notifyListeners();
      // Polite pacing to reduce 429 rate limiting on community sites
      if (!_cancelDownloadRequested && downloadDone < downloadTotal) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    }

    await _storage.saveNovels(novels);
    downloadingNovelId = null;
    notifyListeners();
  }

  void cancelBatchDownload() {
    _cancelDownloadRequested = true;
    notifyListeners();
  }

  Future<Novel> importLocalFile({
    required String fileName,
    required Uint8List bytes,
    String? folderName,
    String? seriesName,
  }) async {
    final imported = _fileImporter.importBytes(
      fileName: fileName,
      bytes: bytes,
      folderName: folderName,
      seriesName: seriesName,
    );
    // Preserve reading place when re-importing same title & format
    final existing = novels
        .where((n) =>
            !n.isRemoved &&
            n.title.toLowerCase() == imported.title.toLowerCase() &&
            n.format == imported.format)
        .firstOrNull;
    if (existing != null) {
      final keepChapter = existing.currentChapterIndex;
      final keepPage = existing.currentPageIndex;
      final keepHighlights = existing.highlights;
      existing.chapters = imported.chapters;
      existing.currentChapterIndex =
          keepChapter.clamp(0, imported.chapters.length - 1);
      existing.currentPageIndex = keepPage;
      existing.highlights = keepHighlights;
      await _storage.saveNovels(novels);
      notifyListeners();
      return existing;
    }

    imported.sortOrder = 0;
    for (final n in novels) {
      n.sortOrder += 1;
    }
    novels.insert(0, imported);
    importsCount++;
    await _storage.saveNovels(novels);
    await _storage.saveCounters(ttsSessionsCount, importsCount);
    notifyListeners();
    return imported;
  }

  Future<void> removeNovel(String id) async {
    final n = findNovel(id);
    if (n == null) return;
    n.isRemoved = true;
    n.removedAt = DateTime.now();
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> restoreNovel(String id) async {
    final n = findNovel(id);
    if (n == null) return;
    n.isRemoved = false;
    n.removedAt = null;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> moveNovelOrder(String id, int delta) async {
    final n = findNovel(id);
    if (n == null) return;
    final list = n.isBook ? activeBooks : activeWebNovels;
    final idx = list.indexWhere((e) => e.id == id);
    final newIdx = (idx + delta).clamp(0, list.length - 1);
    if (idx == newIdx) return;
    final moved = list.removeAt(idx);
    list.insert(newIdx, moved);
    for (int i = 0; i < list.length; i++) {
      list[i].sortOrder = i;
    }
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> updateNovelStatus(String id, ReadingStatus status) async {
    final n = findNovel(id);
    if (n == null) return;
    n.status = status;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> updateNovelFolder(String id, String? folderName) async {
    final n = findNovel(id);
    if (n == null) return;
    n.folderName = (folderName?.trim().isEmpty ?? true) ? null : folderName!.trim();
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> toggleNovelRtl(String id) async {
    final n = findNovel(id);
    if (n == null) return;
    n.isRtl = !n.isRtl;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> setNovelTranslationMeta({
    required String id,
    String? translatedTitle,
    String? translatedSynopsis,
  }) async {
    final n = findNovel(id);
    if (n == null) return;
    n.translatedTitle = translatedTitle;
    n.translatedSynopsis = translatedSynopsis;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> saveCharacterPronoun(
    String novelId,
    String characterId,
    String pronoun,
  ) async {
    final n = findNovel(novelId);
    final c = n?.characters.where((e) => e.id == characterId).firstOrNull;
    if (c == null) return;
    c.pronoun = pronoun;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> saveCharacterVoice(
    String novelId,
    String characterId,
    String voice,
  ) async {
    final n = findNovel(novelId);
    final c = n?.characters.where((e) => e.id == characterId).firstOrNull;
    if (c == null) return;
    c.voiceLabel = voice;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> updateReadingProgress({
    required String novelId,
    required int chapterIndex,
    int pageIndex = 0,
    double scrollOffset = 0,
    bool markRead = false,
  }) async {
    final n = findNovel(novelId);
    if (n == null || n.chapters.isEmpty) return;
    final safeIdx = chapterIndex.clamp(0, n.chapters.length - 1);
    n.currentChapterIndex = safeIdx;
    n.currentPageIndex = pageIndex;
    n.currentScrollOffset = scrollOffset;
    n.lastReadAt = DateTime.now();

    if (markRead && !n.chapters[safeIdx].isRead) {
      n.chapters[safeIdx].isRead = true;
      _recordSessionDelta(
        words: n.chapters[safeIdx].wordCount,
        chapters: 1,
        minutes: (n.chapters[safeIdx].wordCount / settings.wordsPerMinute)
            .ceil()
            .clamp(1, 30),
      );
      if (n.readCount == n.chapters.length) {
        n.status = ReadingStatus.completed;
      }
    }
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> toggleChapterBookmark(String novelId, int chapterIndex) async {
    final n = findNovel(novelId);
    if (n == null || chapterIndex < 0 || chapterIndex >= n.chapters.length) return;
    n.chapters[chapterIndex].isBookmarked =
        !n.chapters[chapterIndex].isBookmarked;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> addHighlight({
    required String novelId,
    required int chapterIndex,
    required int paragraphIndex,
    required String excerpt,
    required HighlightColor color,
    String note = '',
  }) async {
    final n = findNovel(novelId);
    if (n == null) return;
    n.highlights.insert(
      0,
      HighlightNote(
        id: _uuid.v4(),
        novelId: novelId,
        chapterIndex: chapterIndex,
        paragraphIndex: paragraphIndex,
        excerpt: excerpt,
        note: note,
        color: color,
      ),
    );
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> removeHighlight(String novelId, String highlightId) async {
    final n = findNovel(novelId);
    if (n == null) return;
    n.highlights.removeWhere((h) => h.id == highlightId);
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  Future<void> saveChapterTranslation(
    String novelId,
    int chapterIndex,
    String translated,
  ) async {
    final n = findNovel(novelId);
    if (n == null || chapterIndex < 0 || chapterIndex >= n.chapters.length) return;
    n.chapters[chapterIndex].translatedContent = translated;
    await _storage.saveNovels(novels);
    notifyListeners();
  }

  // ---- Reading Sessions & Achievements ----

  String _todayKey() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _recordSessionDelta({int minutes = 0, int words = 0, int chapters = 0}) {
    final key = _todayKey();
    final existing = sessions.where((s) => s.dateKey == key).firstOrNull;
    if (existing != null) {
      existing.minutesRead += minutes;
      existing.wordsRead += words;
      existing.chaptersFinished += chapters;
    } else {
      sessions.add(ReadingSession(
        dateKey: key,
        minutesRead: minutes,
        wordsRead: words,
        chaptersFinished: chapters,
      ));
    }
    _storage.saveSessions(sessions);
  }

  void recordReadingMinutes(int minutes) {
    if (minutes <= 0) return;
    _recordSessionDelta(minutes: minutes);
    notifyListeners();
  }

  int get totalMinutesRead =>
      sessions.fold(0, (sum, s) => sum + s.minutesRead);

  int get totalWordsRead => sessions.fold(0, (sum, s) => sum + s.wordsRead);

  int get totalChaptersRead =>
      sessions.fold(0, (sum, s) => sum + s.chaptersFinished);

  int get totalHighlightsCount =>
      novels.fold(0, (sum, n) => sum + n.highlights.length);

  int get currentStreak {
    final map = {for (final s in sessions) s.dateKey: s.minutesRead};
    int streak = 0;
    var day = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final key =
          '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      if ((map[key] ?? 0) > 0) {
        streak++;
      } else if (i > 0) {
        break;
      }
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  ReaderRankInfo get readerRank => computeReaderRank(totalMinutesRead);

  int metricValue(String metric) {
    switch (metric) {
      case 'chapters':
        return totalChaptersRead;
      case 'minutes':
        return totalMinutesRead;
      case 'words':
        return totalWordsRead;
      case 'books':
        return novels.where((n) => !n.isRemoved).length;
      case 'highlights':
        return totalHighlightsCount;
      case 'vocab':
        return vocab.length;
      case 'streak':
        return currentStreak;
      case 'tts':
        return ttsSessionsCount;
      case 'imports':
        return importsCount;
      default:
        return 0;
    }
  }

  // ---- TTS Helpers ----

  Future<void> playChapterWithTts(
    Novel novel,
    int chapterIndex, {
    int startParagraph = 0,
    bool useTranslated = false,
  }) async {
    if (novel.chapters.isEmpty) return;
    final safeIdx = chapterIndex.clamp(0, novel.chapters.length - 1);
    final chapter = novel.chapters[safeIdx];
    ttsSessionsCount++;
    _storage.saveCounters(ttsSessionsCount, importsCount);
    await tts.startReading(
      novelId: novel.id,
      novelTitle: novel.displayTitle,
      chapterIndex: safeIdx,
      chapterTitle: chapter.title,
      paragraphs: chapter.paragraphs(translated: useTranslated),
      startParagraph: startParagraph,
      replacements: termReplacements,
    );
  }

  void _advanceTtsToNextChapter() {
    final id = tts.currentNovelId;
    if (id == null) return;
    final n = findNovel(id);
    if (n == null) return;
    final nextIdx = tts.currentChapterIndex + 1;
    if (nextIdx < n.chapters.length) {
      updateReadingProgress(novelId: id, chapterIndex: nextIdx, markRead: true);
      playChapterWithTts(n, nextIdx);
    }
  }

  // ---- Vocabulary & Term Replacements ----

  Future<void> saveVocabWord(VocabWord word) async {
    vocab.removeWhere((w) => w.word.toLowerCase() == word.word.toLowerCase());
    vocab.insert(0, word);
    await _storage.saveVocab(vocab);
    notifyListeners();
  }

  Future<void> removeVocabWord(String id) async {
    vocab.removeWhere((w) => w.id == id);
    await _storage.saveVocab(vocab);
    notifyListeners();
  }

  Future<void> bumpVocabMastery(String id, bool correct) async {
    final w = vocab.where((e) => e.id == id).firstOrNull;
    if (w == null) return;
    w.masteryLevel = (w.masteryLevel + (correct ? 1 : -1)).clamp(0, 3);
    await _storage.saveVocab(vocab);
    notifyListeners();
  }

  Future<void> addTermReplacement(String source, String replacement) async {
    if (source.trim().isEmpty) return;
    termReplacements.add(TermReplacement(
      id: _uuid.v4(),
      source: source.trim(),
      replacement: replacement.trim(),
    ));
    tts.updateConfig(replacements: termReplacements);
    await _storage.saveTerms(termReplacements);
    notifyListeners();
  }

  Future<void> removeTermReplacement(String id) async {
    termReplacements.removeWhere((t) => t.id == id);
    tts.updateConfig(replacements: termReplacements);
    await _storage.saveTerms(termReplacements);
    notifyListeners();
  }

  /// Imports `word=replacement` lines from a .txt file.
  Future<int> importTermsFromTxt(String raw) async {
    int count = 0;
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#') || !trimmed.contains('=')) {
        continue;
      }
      final idx = trimmed.indexOf('=');
      final src = trimmed.substring(0, idx).trim();
      final rep = trimmed.substring(idx + 1).trim();
      if (src.isNotEmpty) {
        termReplacements.add(TermReplacement(
          id: _uuid.v4(),
          source: src,
          replacement: rep,
        ));
        count++;
      }
    }
    if (count > 0) {
      tts.updateConfig(replacements: termReplacements);
      await _storage.saveTerms(termReplacements);
      notifyListeners();
    }
    return count;
  }

  // ---- Reading Circles ----

  void toggleJoinCircle(String id) {
    final c = circles.where((e) => e.id == id).firstOrNull;
    if (c == null) return;
    c.joined = !c.joined;
    c.memberCount += c.joined ? 1 : -1;
    notifyListeners();
  }

  void addCircleNote(String circleId, int chapterNumber, String text) {
    final c = circles.where((e) => e.id == circleId).firstOrNull;
    if (c == null || text.trim().isEmpty) return;
    c.notes.add(CircleNote(
      id: _uuid.v4(),
      author: 'You',
      chapterNumber: chapterNumber,
      text: text.trim(),
    ));
    notifyListeners();
  }

  // ---- Settings & Backup ----

  Future<void> updateSettings(void Function(ReaderSettings s) mutate) async {
    mutate(settings);
    _webImporter.corsProxyUrl = settings.corsProxyUrl;
    tts.updateConfig(
      newRate: settings.ttsRate,
      newPitch: settings.ttsPitch,
      voice: settings.ttsVoiceName,
      pauseMs: settings.ttsParagraphPauseMs,
      shouldAutoAdvance: settings.ttsAutoAdvance,
    );
    if (!settings.visibleTabs.contains(activeTab)) {
      activeTab = settings.visibleTabs.first;
    }
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  String exportBackup({String scope = 'all'}) => _storage.exportBackupJson(
        novels: novels,
        settings: settings,
        vocab: vocab,
        terms: termReplacements,
        sessions: sessions,
        scope: scope,
      );

  /// Restores a JSON backup. When [replace] is true and backup scope is
  /// `'books'`, only imported books are replaced—web novels stay untouched!
  Future<int> restoreBackup(String jsonRaw, {bool replace = false}) async {
    final data = _storage.decodeBackupJson(jsonRaw);
    final scope = (data['scope'] as String?) ?? 'all';
    final restored = (data['novels'] as List)
        .map((e) => Novel.fromJson(e as Map<String, dynamic>))
        .toList();

    if (replace) {
      if (scope == 'books') {
        novels.removeWhere((n) => n.isBook);
      } else if (scope == 'novels') {
        novels.removeWhere((n) => !n.isBook);
      } else {
        novels.clear();
      }
    }

    int count = 0;
    for (final incoming in restored) {
      final idx = novels.indexWhere((n) => n.id == incoming.id);
      if (idx >= 0) {
        novels[idx] = incoming;
      } else {
        novels.add(incoming);
      }
      count++;
    }

    if (scope == 'all') {
      if (data['settings'] is Map<String, dynamic>) {
        settings = ReaderSettings.fromJson(data['settings'] as Map<String, dynamic>);
      }
      if (data['vocab'] is List) {
        vocab = (data['vocab'] as List)
            .map((e) => VocabWord.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['terms'] is List) {
        termReplacements = (data['terms'] as List)
            .map((e) => TermReplacement.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['sessions'] is List) {
        sessions = (data['sessions'] as List)
            .map((e) => ReadingSession.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    await _persistAll();
    notifyListeners();
    return count;
  }

  @override
  void dispose() {
    tts.removeListener(_onTtsChanged);
    tts.dispose();
    super.dispose();
  }
}
