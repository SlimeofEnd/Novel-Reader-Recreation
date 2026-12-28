import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/novel.dart';
import '../models/reader_settings.dart';
import '../models/study_models.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.controller,
    required this.novelId,
    this.initialChapterIndex,
  });

  final AppController controller;
  final String novelId;
  final int? initialChapterIndex;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _uuid = const Uuid();
  final _scrollCtrl = ScrollController();
  late final PageController _pageCtrl;

  late int _chapterIdx;
  bool _chromeVisible = true;
  bool _showTranslation = false;
  bool _translatingChapter = false;
  bool _speedReadOpen = false;
  bool _speedReadPlaying = false;
  int _speedWordIdx = 0;
  int _currentPage = 0;
  int _sessionSeconds = 0;
  bool _loadingOnlineChapter = false;
  String? _onlineError;
  Timer? _sessionTimer;
  Timer? _autoTurnTimer;
  Timer? _speedTimer;

  @override
  void initState() {
    super.initState();
    final novel = widget.controller.findNovel(widget.novelId);
    _chapterIdx = (widget.initialChapterIndex ?? novel?.currentChapterIndex ?? 0)
        .clamp(0, (novel?.chapters.length ?? 1) - 1);
    _pageCtrl = PageController();

    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _sessionSeconds++;
      if (_sessionSeconds % 60 == 0) {
        widget.controller.recordReadingMinutes(1);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.updateReadingProgress(
        novelId: widget.novelId,
        chapterIndex: _chapterIdx,
      );
      _syncAutoTurnTimer();
      _ensureCurrentChapterLoaded();
    });
  }

  Future<void> _ensureCurrentChapterLoaded({bool forceReload = false}) async {
    final novel = widget.controller.findNovel(widget.novelId);
    if (novel == null || novel.chapters.isEmpty) return;
    final ch = novel.chapters[_chapterIdx.clamp(0, novel.chapters.length - 1)];
    if (!forceReload && ch.content.trim().isNotEmpty) {
      if (_onlineError != null) setState(() => _onlineError = null);
      return;
    }
    if (ch.sourceUrl == null || ch.sourceUrl!.isEmpty) return;

    setState(() {
      _loadingOnlineChapter = true;
      _onlineError = null;
    });
    final reqIdx = _chapterIdx;
    try {
      await widget.controller.fetchRemoteChapter(novel.id, ch.index);
    } catch (e) {
      if (mounted && _chapterIdx == reqIdx) {
        setState(() => _onlineError = e.toString());
      }
    } finally {
      if (mounted && _chapterIdx == reqIdx) {
        setState(() => _loadingOnlineChapter = false);
      }
    }
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _autoTurnTimer?.cancel();
    _speedTimer?.cancel();
    _scrollCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _syncAutoTurnTimer() {
    _autoTurnTimer?.cancel();
    final s = widget.controller.settings;
    if (!s.autoTurnEnabled || s.mode == ReaderMode.scroll) return;
    final secsPerPage = (180 / (s.wordsPerMinute / 60)).round().clamp(8, 120);
    _autoTurnTimer = Timer.periodic(Duration(seconds: secsPerPage), (_) {
      if (!mounted) return;
      if (_pageCtrl.hasClients) {
        _pageCtrl.nextPage(
          duration: s.eInkMode ? Duration.zero : const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _switchChapter(int newIndex, {bool markPrevRead = false}) {
    final novel = widget.controller.findNovel(widget.novelId);
    if (novel == null || novel.chapters.isEmpty) return;
    if (markPrevRead) {
      widget.controller.updateReadingProgress(
        novelId: novel.id,
        chapterIndex: _chapterIdx,
        markRead: true,
      );
    }
    final safe = newIndex.clamp(0, novel.chapters.length - 1);
    setState(() {
      _chapterIdx = safe;
      _currentPage = 0;
      _speedWordIdx = 0;
      _onlineError = null;
      _showTranslation = false;
    });
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
    if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(0);
    widget.controller.updateReadingProgress(
      novelId: novel.id,
      chapterIndex: safe,
    );
    _ensureCurrentChapterLoaded();
  }

  List<List<String>> _paginate(List<String> paragraphs, int wordsPerPage) {
    final pages = <List<String>>[];
    final current = <String>[];
    int count = 0;
    for (final p in paragraphs) {
      final w = p.split(RegExp(r'\s+')).length;
      if (current.isNotEmpty && count + w > wordsPerPage) {
        pages.add(List.from(current));
        current.clear();
        count = 0;
      }
      current.add(p);
      count += w;
    }
    if (current.isNotEmpty) pages.add(current);
    return pages.isEmpty ? [const ['(No text in chapter)']] : pages;
  }

  Future<void> _translateCurrentChapter(Novel novel, Chapter ch) async {
    setState(() => _translatingChapter = true);
    try {
      final translated = await widget.controller.translator.translateText(
        text: ch.content,
        settings: widget.controller.settings,
      );
      await widget.controller.saveChapterTranslation(novel.id, ch.index, translated);
      setState(() => _showTranslation = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Translation unavailable: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _translatingChapter = false);
    }
  }

  void _openParagraphTools(Novel novel, Chapter ch, int pIdx, String rawText) {
    final p = ArcPalette.fromSettings(widget.controller.settings);
    final noteCtrl = TextEditingController();
    HighlightColor pickedColor = HighlightColor.amber;
    final words = rawText
        .split(RegExp(r'\s+'))
        .map((w) => w.replaceAll(RegExp(r"[^a-zA-Z'-]"), ''))
        .where((w) => w.length > 3)
        .toSet()
        .take(14)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Passage Tools',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: highlightColorValue(pickedColor, p.brightness),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    rawText.length > 220 ? '${rawText.substring(0, 217)}…' : rawText,
                    style: TextStyle(color: p.textPrimary, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('Highlight:', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                    const SizedBox(width: 10),
                    ...HighlightColor.values.map((col) {
                      final selected = col == pickedColor;
                      return GestureDetector(
                        onTap: () => setSheet(() => pickedColor = col),
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: highlightColorValue(col, p.brightness).withValues(alpha: 0.95),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? p.textPrimary : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Add a margin note (optional)…',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        widget.controller.addHighlight(
                          novelId: novel.id,
                          chapterIndex: ch.index,
                          paragraphIndex: pIdx,
                          excerpt: rawText,
                          color: pickedColor,
                          note: noteCtrl.text.trim(),
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Saved to Notebook.')),
                        );
                      },
                      icon: const Icon(Icons.border_color, size: 16),
                      label: const Text('Save Highlight'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.controller.playChapterWithTts(
                          novel,
                          ch.index,
                          startParagraph: pIdx,
                          useTranslated: _showTranslation,
                        );
                      },
                      icon: const Icon(Icons.headphones, size: 16),
                      label: const Text('Read from Here'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final tr = await widget.controller.translator.translateText(
                            text: rawText,
                            settings: widget.controller.settings,
                          );
                          if (ctx.mounted) {
                            showDialog(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                title: Text('Translation (${widget.controller.settings.targetLanguage})'),
                                content: Text(tr),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx),
                                    child: const Text('Close'),
                                  ),
                                ],
                              ),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('$e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.translate, size: 16),
                      label: const Text('Translate'),
                    ),
                  ],
                ),
                if (words.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Tap a word to define & save:',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: words
                        .map((w) => ActionChip(
                              label: Text(w, style: const TextStyle(fontSize: 12)),
                              onPressed: () => _lookupAndShowWord(ctx, w, rawText, novel.title),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _lookupAndShowWord(
    BuildContext context,
    String word,
    String sentence,
    String novelTitle,
  ) async {
    final res = await widget.controller.translator.lookupWord(word);
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('${res.word}  ·  ${res.partOfSpeech}'),
        content: Text(res.definition),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              final messenger = ScaffoldMessenger.of(this.context);
              widget.controller.saveVocabWord(VocabWord(
                id: _uuid.v4(),
                word: res.word,
                partOfSpeech: res.partOfSpeech,
                definition: res.definition,
                contextSentence: sentence,
                novelTitle: novelTitle,
              ));
              Navigator.pop(dCtx);
              messenger.showSnackBar(
                SnackBar(content: Text('Saved "${res.word}" to Vocabulary.')),
              );
            },
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Save Word'),
          ),
        ],
      ),
    );
  }

  void _openStoryCompanionSheet(Novel novel) {
    final p = ArcPalette.fromSettings(widget.controller.settings);
    final recap = widget.controller.companion.buildSpoilerFreeRecap(novel, _chapterIdx);
    final qCtrl = TextEditingController();
    String? answer;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => DefaultTabController(
            length: 3,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, color: p.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Story Recap (Spoiler-Free)',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Scoped strictly through Chapter ${_chapterIdx + 1}',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  TabBar(
                    labelColor: p.accent,
                    unselectedLabelColor: p.textSecondary,
                    indicatorColor: p.accent,
                    tabs: const [
                      Tab(text: 'Recap'),
                      Tab(text: 'People'),
                      Tab(text: 'Ask'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: TabBarView(
                      children: [
                        ListView.separated(
                          controller: scrollCtrl,
                          itemCount: recap.chapterSummaries.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final s = recap.chapterSummaries[i];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.title,
                                      style: TextStyle(
                                        color: p.accent,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.summary,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 12.5,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        ListView(
                          children: [
                            ...recap.visibleCharacters.map((ch) => ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: p.accentSoft,
                                    child: Text(ch.name[0],
                                        style: TextStyle(color: p.accent)),
                                  ),
                                  title: Text(ch.name,
                                      style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('${ch.role} · ${ch.description}'),
                                )),
                            if (recap.recurringPlaces.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text('Places Seen So Far',
                                  style: TextStyle(
                                      color: p.textPrimary,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: recap.recurringPlaces
                                    .map((pl) => Chip(label: Text(pl)))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                        ListView(
                          children: [
                            TextField(
                              controller: qCtrl,
                              decoration: const InputDecoration(
                                hintText: 'e.g. Who is Oswin? Where is the lantern?',
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton(
                              onPressed: () {
                                setSheet(() {
                                  answer = widget.controller.companion.askSpoilerFree(
                                    novel,
                                    _chapterIdx,
                                    qCtrl.text,
                                  );
                                });
                              },
                              child: const Text('Ask Companion'),
                            ),
                            if (answer != null) ...[
                              const SizedBox(height: 14),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(
                                    answer!,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openAppearanceSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(
        listenable: widget.controller,
        builder: (ctx, _) {
          final s = widget.controller.settings;
          final p = ArcPalette.fromSettings(s);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Reader Appearance',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Text('Theme', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ReaderThemeId.values.map((t) {
                    return ChoiceChip(
                      label: Text(t.name.toUpperCase()),
                      selected: !s.eInkMode && s.themeId == t,
                      onSelected: (_) => widget.controller.updateSettings((cfg) {
                        cfg.eInkMode = false;
                        cfg.themeId = t;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('E-ink High-Contrast Mode'),
                  subtitle: const Text('Removes animations & shadows for e-paper displays'),
                  value: s.eInkMode,
                  onChanged: (v) =>
                      widget.controller.updateSettings((cfg) => cfg.eInkMode = v),
                ),
                const Divider(),
                Text('Reading Mode', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 8),
                SegmentedButton<ReaderMode>(
                  segments: const [
                    ButtonSegment(value: ReaderMode.scroll, label: Text('Scroll')),
                    ButtonSegment(value: ReaderMode.slidePage, label: Text('Slide')),
                    ButtonSegment(value: ReaderMode.curlPage, label: Text('Curl')),
                  ],
                  selected: {s.mode},
                  onSelectionChanged: (sel) {
                    widget.controller.updateSettings((cfg) => cfg.mode = sel.first);
                    _syncAutoTurnTimer();
                  },
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-turn Pages'),
                  subtitle: Text('Advances pages at ~${s.wordsPerMinute} WPM pace'),
                  value: s.autoTurnEnabled,
                  onChanged: (v) {
                    widget.controller.updateSettings((cfg) => cfg.autoTurnEnabled = v);
                    _syncAutoTurnTimer();
                  },
                ),
                const SizedBox(height: 8),
                Text('Font Family', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ReaderFontFamily.values.map((f) {
                    return ChoiceChip(
                      label: Text(f.name[0].toUpperCase() + f.name.substring(1)),
                      selected: s.fontFamily == f,
                      onSelected: (_) =>
                          widget.controller.updateSettings((cfg) => cfg.fontFamily = f),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                _sliderRow('Font size', '${s.fontSize.toStringAsFixed(1)} pt', s.fontSize, 13, 30,
                    (v) => widget.controller.updateSettings((cfg) => cfg.fontSize = v)),
                _sliderRow('Line spacing', s.lineHeight.toStringAsFixed(2), s.lineHeight, 1.25, 2.2,
                    (v) => widget.controller.updateSettings((cfg) => cfg.lineHeight = v)),
                _sliderRow('Side margins', '${s.horizontalMargin.round()} px', s.horizontalMargin, 8, 56,
                    (v) => widget.controller.updateSettings((cfg) => cfg.horizontalMargin = v)),
                _sliderRow('Top/bottom margin', '${s.verticalMargin.round()} px', s.verticalMargin, 8, 60,
                    (v) => widget.controller.updateSettings((cfg) => cfg.verticalMargin = v)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Text Alignment'),
                    SegmentedButton<ReaderAlign>(
                      segments: const [
                        ButtonSegment(value: ReaderAlign.left, label: Text('Left')),
                        ButtonSegment(value: ReaderAlign.justify, label: Text('Justify')),
                      ],
                      selected: {s.textAlign},
                      onSelectionChanged: (sel) => widget.controller
                          .updateSettings((cfg) => cfg.textAlign = sel.first),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sliderRow(
    String label,
    String value,
    double current,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          ],
        ),
        Slider(value: current.clamp(min, max), min: min, max: max, onChanged: onChanged),
      ],
    );
  }

  void _toggleSpeedRead(List<String> words) {
    _speedTimer?.cancel();
    if (_speedReadPlaying) {
      setState(() => _speedReadPlaying = false);
      return;
    }
    setState(() => _speedReadPlaying = true);
    final ms = (60000 / widget.controller.settings.speedReadWpm).round().clamp(100, 1000);
    _speedTimer = Timer.periodic(Duration(milliseconds: ms), (t) {
      if (!mounted || !_speedReadPlaying) {
        t.cancel();
        return;
      }
      if (_speedWordIdx + 1 >= words.length) {
        setState(() => _speedReadPlaying = false);
        t.cancel();
      } else {
        setState(() => _speedWordIdx++);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final s = c.settings;
        final p = ArcPalette.fromSettings(s);
        final novel = c.findNovel(widget.novelId);
        if (novel == null || novel.chapters.isEmpty) {
          return Scaffold(
            backgroundColor: p.readerBg,
            appBar: AppBar(),
            body: const Center(child: Text('Chapter unavailable.')),
          );
        }

        final ch = novel.chapters[_chapterIdx.clamp(0, novel.chapters.length - 1)];
        final paragraphs = ch.paragraphs(translated: _showTranslation);
        final allWords = paragraphs.join(' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        final highlightMap = <int, HighlightNote>{
          for (final h in novel.highlights.where((h) => h.chapterIndex == ch.index))
            h.paragraphIndex: h,
        };
        final ttsActiveHere = c.tts.currentNovelId == novel.id &&
            c.tts.currentChapterIndex == ch.index &&
            c.tts.isPlaying;

        final textStyle = readerTextStyle(settings: s, color: p.readerText);
        final wordsRemaining = allWords.length * (1 - (_currentPage / 4).clamp(0.0, 0.9));
        final minutesLeft = (wordsRemaining / s.wordsPerMinute).ceil().clamp(1, 99);

        final contentBody = _loadingOnlineChapter
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: p.accent),
                    const SizedBox(height: 16),
                    Text(
                      'Streaming chapter from ${novel.sourceName}…',
                      style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ch.title,
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              )
            : (_onlineError != null && ch.content.trim().isEmpty)
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_off_rounded, size: 44, color: p.accent),
                                const SizedBox(height: 12),
                                Text(
                                  'Couldn\'t load chapter online',
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _onlineError!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: p.textSecondary, fontSize: 12.8, height: 1.45),
                                ),
                                const SizedBox(height: 18),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () => _ensureCurrentChapterLoaded(forceReload: true),
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: const Text('Retry'),
                                    ),
                                    if (ch.sourceUrl != null)
                                      OutlinedButton.icon(
                                        onPressed: () => launchUrl(
                                          Uri.parse(ch.sourceUrl!),
                                          mode: LaunchMode.externalApplication,
                                        ),
                                        icon: const Icon(Icons.open_in_new, size: 16),
                                        label: const Text('Open in Browser'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : Directionality(
                    textDirection: novel.isRtl ? TextDirection.rtl : TextDirection.ltr,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => setState(() => _chromeVisible = !_chromeVisible),
                      child: s.mode == ReaderMode.scroll
                          ? _buildScrollReader(novel, ch, paragraphs, highlightMap, ttsActiveHere, textStyle, p, s)
                          : _buildPagedReader(novel, ch, paragraphs, highlightMap, ttsActiveHere, textStyle, p, s),
                    ),
                  );

        return Scaffold(
          backgroundColor: p.readerBg,
          drawer: _buildChapterDrawer(novel, p),
          body: Stack(
            children: [
              Positioned.fill(child: contentBody),

              // Top overlay bar
              if (_chromeVisible)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border(bottom: BorderSide(color: p.border)),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.arrow_back, color: p.textPrimary),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  novel.displayTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  ch.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (ch.sourceUrl != null && !ch.isDownloaded)
                            IconButton(
                              tooltip: 'Save chapter offline',
                              icon: Icon(Icons.cloud_download_outlined, color: p.accent),
                              onPressed: () async {
                                try {
                                  await c.fetchRemoteChapter(novel.id, ch.index, saveOffline: true);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Chapter saved offline.')),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('$e')),
                                    );
                                  }
                                }
                              },
                            ),
                          IconButton(
                            tooltip: 'Story Recap',
                            icon: Icon(Icons.auto_awesome_outlined, color: p.accent),
                            onPressed: () => _openStoryCompanionSheet(novel),
                          ),
                          IconButton(
                            tooltip: ch.isBookmarked ? 'Remove bookmark' : 'Bookmark chapter',
                            icon: Icon(
                              ch.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                              color: ch.isBookmarked ? p.accent : p.textPrimary,
                            ),
                            onPressed: () => c.toggleChapterBookmark(novel.id, ch.index),
                          ),
                          Builder(
                            builder: (ctx) => IconButton(
                              tooltip: 'Contents',
                              icon: Icon(Icons.list_rounded, color: p.textPrimary),
                              onPressed: () => Scaffold.of(ctx).openDrawer(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // RSVP Speed Reader overlay
              if (_speedReadOpen)
                Positioned.fill(
                  child: Container(
                    color: p.readerBg.withValues(alpha: 0.96),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'SPEED READ · ${s.speedReadWpm} WPM',
                          style: TextStyle(
                            color: p.accent,
                            letterSpacing: 1.2,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: p.border),
                          ),
                          child: Center(
                            child: Text(
                              allWords.isEmpty
                                  ? '—'
                                  : allWords[_speedWordIdx.clamp(0, allWords.length - 1)],
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.outlined(
                              icon: const Icon(Icons.replay_5),
                              onPressed: () => setState(() =>
                                  _speedWordIdx = (_speedWordIdx - 10).clamp(0, allWords.length - 1)),
                            ),
                            const SizedBox(width: 14),
                            FilledButton.icon(
                              onPressed: () => _toggleSpeedRead(allWords),
                              icon: Icon(_speedReadPlaying ? Icons.pause : Icons.play_arrow),
                              label: Text(_speedReadPlaying ? 'Pause' : 'Play'),
                            ),
                            const SizedBox(width: 14),
                            IconButton.outlined(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _speedTimer?.cancel();
                                setState(() {
                                  _speedReadOpen = false;
                                  _speedReadPlaying = false;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Slider(
                          value: s.speedReadWpm.toDouble(),
                          min: 150,
                          max: 700,
                          divisions: 11,
                          label: '${s.speedReadWpm} WPM',
                          onChanged: (v) {
                            c.updateSettings((cfg) => cfg.speedReadWpm = v.round());
                            if (_speedReadPlaying) {
                              _speedReadPlaying = false;
                              _toggleSpeedRead(allWords);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              // Bottom floating toolbar
              if (_chromeVisible && !_speedReadOpen)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border(top: BorderSide(color: p.border)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Ch ${_chapterIdx + 1}/${novel.chapters.length}',
                                  style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                                ),
                                Text(
                                  '$minutesLeft min left',
                                  style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              IconButton(
                                tooltip: 'Previous chapter',
                                icon: Icon(Icons.chevron_left, color: p.textPrimary),
                                onPressed: _chapterIdx > 0
                                    ? () => _switchChapter(_chapterIdx - 1)
                                    : null,
                              ),
                              IconButton(
                                tooltip: 'Listen (TTS)',
                                icon: Icon(
                                  ttsActiveHere
                                      ? Icons.pause_circle_filled
                                      : Icons.headphones_outlined,
                                  color: ttsActiveHere ? p.accent : p.textPrimary,
                                ),
                                onPressed: () {
                                  if (ttsActiveHere) {
                                    c.tts.togglePlayPause();
                                  } else {
                                    c.playChapterWithTts(
                                      novel,
                                      ch.index,
                                      useTranslated: _showTranslation,
                                    );
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Speed read',
                                icon: Icon(Icons.bolt_outlined, color: p.textPrimary),
                                onPressed: () => setState(() => _speedReadOpen = true),
                              ),
                              IconButton(
                                tooltip: _showTranslation ? 'Show original' : 'Translate chapter',
                                icon: _translatingChapter
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Icon(
                                        Icons.translate,
                                        color: _showTranslation ? p.accent : p.textPrimary,
                                      ),
                                onPressed: () {
                                  if (_showTranslation) {
                                    setState(() => _showTranslation = false);
                                  } else if (ch.translatedContent != null &&
                                      ch.translatedContent!.isNotEmpty) {
                                    setState(() => _showTranslation = true);
                                  } else {
                                    _translateCurrentChapter(novel, ch);
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Appearance & fonts',
                                icon: Icon(Icons.text_fields, color: p.textPrimary),
                                onPressed: _openAppearanceSheet,
                              ),
                              IconButton(
                                tooltip: 'Next chapter',
                                icon: Icon(Icons.chevron_right, color: p.textPrimary),
                                onPressed: _chapterIdx + 1 < novel.chapters.length
                                    ? () => _switchChapter(_chapterIdx + 1, markPrevRead: true)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScrollReader(
    Novel novel,
    Chapter ch,
    List<String> paragraphs,
    Map<int, HighlightNote> highlights,
    bool ttsActiveHere,
    TextStyle textStyle,
    ArcPalette p,
    ReaderSettings s,
  ) {
    return ListView(
      controller: _scrollCtrl,
      padding: EdgeInsets.fromLTRB(
        s.horizontalMargin,
        s.verticalMargin + 68,
        s.horizontalMargin,
        s.verticalMargin + 110,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  ch.title,
                  style: textStyle.copyWith(
                    fontSize: s.fontSize + 5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Divider(color: p.border),
                const SizedBox(height: 18),
                ...List.generate(paragraphs.length, (i) {
                  final raw = paragraphs[i];
                  final isSpoken =
                      ttsActiveHere && widget.controller.tts.currentParagraphIndex == i;
                  final hl = highlights[i];
                  return GestureDetector(
                    onTap: () => _openParagraphTools(novel, ch, i, raw),
                    child: Container(
                      margin: EdgeInsets.only(bottom: s.paragraphSpacing),
                      padding: (isSpoken || hl != null)
                          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
                          : EdgeInsets.zero,
                      decoration: BoxDecoration(
                        color: isSpoken
                            ? p.accentSoft
                            : hl != null
                                ? highlightColorValue(hl.color, p.brightness)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: isSpoken
                            ? Border(left: BorderSide(color: p.accent, width: 3))
                            : null,
                      ),
                      child: Text(
                        raw,
                        textAlign: s.textAlign == ReaderAlign.justify
                            ? TextAlign.justify
                            : TextAlign.start,
                        style: textStyle,
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_chapterIdx > 0)
                      OutlinedButton.icon(
                        onPressed: () => _switchChapter(_chapterIdx - 1),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Previous'),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton.icon(
                      onPressed: _chapterIdx + 1 < novel.chapters.length
                          ? () => _switchChapter(_chapterIdx + 1, markPrevRead: true)
                          : () {
                              widget.controller.updateReadingProgress(
                                novelId: novel.id,
                                chapterIndex: _chapterIdx,
                                markRead: true,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Chapter marked complete!')),
                              );
                            },
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(
                        _chapterIdx + 1 < novel.chapters.length
                            ? 'Next Chapter'
                            : 'Finish',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPagedReader(
    Novel novel,
    Chapter ch,
    List<String> paragraphs,
    Map<int, HighlightNote> highlights,
    bool ttsActiveHere,
    TextStyle textStyle,
    ArcPalette p,
    ReaderSettings s,
  ) {
    final pages = _paginate(paragraphs, 115);
    return PageView.builder(
      controller: _pageCtrl,
      itemCount: pages.length,
      onPageChanged: (i) => setState(() => _currentPage = i),
      itemBuilder: (context, pageIdx) {
        final pageParas = pages[pageIdx];
        final isCurl = s.mode == ReaderMode.curlPage;
        return AnimatedBuilder(
          animation: _pageCtrl,
          builder: (context, child) {
            double rot = 0;
            if (isCurl && _pageCtrl.position.haveDimensions) {
              final delta = (_pageCtrl.page ?? pageIdx.toDouble()) - pageIdx;
              rot = (delta * 0.25).clamp(-0.35, 0.35);
            }
            return Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(rot),
              child: child,
            );
          },
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                s.horizontalMargin,
                s.verticalMargin + 44,
                s.horizontalMargin,
                s.verticalMargin + 64,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pageIdx == 0) ...[
                        Text(
                          ch.title,
                          style: textStyle.copyWith(
                            fontSize: s.fontSize + 4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: pageParas
                                .map((raw) => Padding(
                                      padding: EdgeInsets.only(bottom: s.paragraphSpacing),
                                      child: GestureDetector(
                                        onTap: () => _openParagraphTools(novel, ch, 0, raw),
                                        child: Text(
                                          raw,
                                          textAlign: s.textAlign == ReaderAlign.justify
                                              ? TextAlign.justify
                                              : TextAlign.start,
                                          style: textStyle,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                      Text(
                        'Page ${pageIdx + 1} of ${pages.length}${isCurl ? " · Curl" : " · Slide"}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChapterDrawer(Novel novel, ArcPalette p) {
    return Drawer(
      backgroundColor: p.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                novel.displayTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Divider(height: 1, color: p.border),
            Expanded(
              child: ListView.builder(
                itemCount: novel.chapters.length,
                itemBuilder: (_, i) {
                  final ch = novel.chapters[i];
                  final selected = i == _chapterIdx;
                  return ListTile(
                    selected: selected,
                    selectedTileColor: p.accentSoft,
                    title: Text(
                      ch.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? p.accent : p.textPrimary,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 13.5,
                      ),
                    ),
                    trailing: ch.isRead
                        ? Icon(Icons.check_circle_outline,
                            size: 16, color: p.textSecondary)
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      _switchChapter(i);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
