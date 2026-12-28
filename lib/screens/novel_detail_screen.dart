import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/novel.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';
import 'comic_reader_screen.dart';
import 'reader_screen.dart';

class NovelDetailScreen extends StatefulWidget {
  const NovelDetailScreen({
    super.key,
    required this.controller,
    required this.novelId,
  });

  final AppController controller;
  final String novelId;

  @override
  State<NovelDetailScreen> createState() => _NovelDetailScreenState();
}

class _NovelDetailScreenState extends State<NovelDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _reverseChapters = false;
  bool _refreshingToc = false;
  int _selectedChunk = 0;
  String _chapterSearch = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showFullScreenCover(Novel novel) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (_) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: BookCover(novel: novel, borderRadius: 18),
                  ),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton.filled(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refreshToc(Novel novel) async {
    setState(() => _refreshingToc = true);
    try {
      final added = await widget.controller.refreshNovelToc(novel.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              added > 0
                  ? 'Found $added new chapter${added == 1 ? '' : 's'}!'
                  : 'Chapter list is already up to date.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Refresh failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshingToc = false);
    }
  }

  void _openDownloadSheet(Novel novel, ArcPalette p) {
    final pending = novel.chapters
        .where((ch) => (!ch.isDownloaded || ch.content.trim().isEmpty) && ch.sourceUrl != null)
        .length;
    if (pending == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All chapters are already saved offline!')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Download Chapters Offline',
              style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '$pending chapter${pending == 1 ? '' : 's'} available to download from ${novel.sourceName}. You can also read any chapter online without downloading.',
              style: TextStyle(color: p.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: Icon(Icons.looks_one_outlined, color: p.accent),
              title: const Text('Next 10 chapters'),
              onTap: () {
                Navigator.pop(ctx);
                widget.controller.downloadBatch(novel.id, maxCount: 10);
              },
            ),
            ListTile(
              leading: Icon(Icons.filter_none_outlined, color: p.accent),
              title: const Text('Next 25 chapters'),
              onTap: () {
                Navigator.pop(ctx);
                widget.controller.downloadBatch(novel.id, maxCount: 25);
              },
            ),
            ListTile(
              leading: Icon(Icons.bookmark_added_outlined, color: p.accent),
              title: const Text('All unread chapters'),
              onTap: () {
                Navigator.pop(ctx);
                widget.controller.downloadBatch(novel.id, unreadOnly: true);
              },
            ),
            ListTile(
              leading: Icon(Icons.download_for_offline_outlined, color: p.accent),
              title: Text('All remaining ($pending)'),
              onTap: () {
                Navigator.pop(ctx);
                widget.controller.downloadBatch(novel.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _translateMeta(Novel novel) async {
    try {
      final tTitle = await widget.controller.translator.translateText(
        text: novel.title,
        settings: widget.controller.settings,
      );
      final tSyn = await widget.controller.translator.translateText(
        text: novel.synopsis,
        settings: widget.controller.settings,
      );
      await widget.controller.setNovelTranslationMeta(
        id: novel.id,
        translatedTitle: tTitle,
        translatedSynopsis: tSyn,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Title & synopsis translated.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Translation failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final p = ArcPalette.fromSettings(c.settings);
        final novel = c.findNovel(widget.novelId);
        if (novel == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Title not found.')),
          );
        }

        final isDownloadingThis = c.isDownloading && c.downloadingNovelId == novel.id;
        final related = c.novels
            .where((n) => !n.isRemoved && n.id != novel.id)
            .take(4)
            .toList();

        return Scaffold(
          backgroundColor: p.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            actions: [
              if (novel.isOnlineSource)
                IconButton(
                  tooltip: 'Check for new chapters',
                  icon: _refreshingToc
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.refresh, color: p.textPrimary),
                  onPressed: _refreshingToc ? null : () => _refreshToc(novel),
                ),
              IconButton(
                tooltip: novel.isRtl ? 'RTL Enabled' : 'Switch to RTL',
                icon: Icon(
                  novel.isRtl
                      ? Icons.format_textdirection_r_to_l
                      : Icons.format_textdirection_l_to_r,
                  color: novel.isRtl ? p.accent : p.textSecondary,
                ),
                onPressed: () => c.toggleNovelRtl(novel.id),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'browser':
                      if (novel.sourceUrl != null) {
                        await launchUrl(
                          Uri.parse(novel.sourceUrl!),
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    case 'translate':
                      await _translateMeta(novel);
                    case 'reset_translate':
                      await c.setNovelTranslationMeta(
                        id: novel.id,
                        translatedTitle: null,
                        translatedSynopsis: null,
                      );
                    case 'folder':
                      _promptFolder(novel);
                    case 'remove':
                      await c.removeNovel(novel.id);
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Moved to Reading History (can restore in Stats).'),
                          ),
                        );
                      }
                  }
                },
                itemBuilder: (_) => [
                  if (novel.isOnlineSource)
                    const PopupMenuItem(
                      value: 'browser',
                      child: Text('Open source in browser'),
                    ),
                  const PopupMenuItem(
                    value: 'translate',
                    child: Text('Translate title & synopsis'),
                  ),
                  if (novel.translatedTitle != null ||
                      novel.translatedSynopsis != null)
                    const PopupMenuItem(
                      value: 'reset_translate',
                      child: Text('Restore original title & synopsis'),
                    ),
                  const PopupMenuItem(
                    value: 'folder',
                    child: Text('Assign to folder…'),
                  ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove from shelf'),
                  ),
                ],
              ),
            ],
          ),
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    // Atmospheric blurred cover backdrop
                    if (!c.settings.eInkMode &&
                        (novel.coverAsset != null || novel.coverUrl != null))
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 220,
                        child: ClipRect(
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                            child: Opacity(
                              opacity: p.brightness == Brightness.dark ? 0.28 : 0.16,
                              child: novel.coverAsset != null
                                  ? Image.asset(novel.coverAsset!, fit: BoxFit.cover)
                                  : Image.network(novel.coverUrl!, fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const SizedBox.shrink()),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 224,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              p.background,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => _showFullScreenCover(novel),
                                child: BookCover(
                                  novel: novel,
                                  width: 118,
                                  height: 172,
                                  borderRadius: 14,
                                  showProgress: true,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      novel.displayTitle,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        height: 1.18,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      novel.author,
                                      style: TextStyle(
                                        color: p.accent,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${novel.sourceName} · ${novel.chapters.length} ch · ${novel.downloadedCount} offline',
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    DropdownButton<ReadingStatus>(
                                      value: novel.status,
                                      isDense: true,
                                      underline: const SizedBox.shrink(),
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: ReadingStatus.reading, child: Text('Reading')),
                                        DropdownMenuItem(value: ReadingStatus.planToRead, child: Text('Plan to Read')),
                                        DropdownMenuItem(value: ReadingStatus.completed, child: Text('Completed')),
                                        DropdownMenuItem(value: ReadingStatus.paused, child: Text('Paused')),
                                      ],
                                      onChanged: (st) {
                                        if (st != null) c.updateNovelStatus(novel.id, st);
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: novel.genres
                                          .take(4)
                                          .map((g) => Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: p.surfaceElevated,
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(color: p.border),
                                                ),
                                                child: Text(
                                                  g,
                                                  style: TextStyle(
                                                    color: p.textSecondary,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Primary action bar: Read / Listen / Download
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: FilledButton.icon(
                                    onPressed: () => _openReader(novel, novel.currentChapterIndex),
                                    icon: Icon(novel.format == BookFormat.cbz
                                        ? Icons.photo_library_outlined
                                        : Icons.menu_book),
                                    label: Text(
                                      novel.currentChapterIndex > 0
                                          ? 'Continue Ch ${novel.currentChapterIndex + 1}'
                                          : 'Start Reading',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (novel.format != BookFormat.cbz)
                                SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                    ),
                                    onPressed: () => c.playChapterWithTts(
                                      novel,
                                      novel.currentChapterIndex,
                                    ),
                                    child: Icon(Icons.headphones, color: p.accent, size: 20),
                                  ),
                                ),
                              if (novel.isOnlineSource) ...[
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                    ),
                                    onPressed: isDownloadingThis
                                        ? c.cancelBatchDownload
                                        : () => _openDownloadSheet(novel, p),
                                    child: Icon(
                                      isDownloadingThis
                                          ? Icons.stop_circle_outlined
                                          : Icons.download_rounded,
                                      color: p.accent,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),

                          // Live batch download progress bar
                          if (isDownloadingThis) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: p.accentSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.accent.withValues(alpha: 0.45)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.downloadStatus,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${c.downloadDone}/${c.downloadTotal}'
                                        '${c.downloadFailed > 0 ? " (${c.downloadFailed} failed)" : ""}',
                                        style: TextStyle(
                                          color: p.accent,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: c.downloadProgress,
                                    minHeight: 6,
                                    backgroundColor: p.surface,
                                    valueColor: AlwaysStoppedAnimation(p.accent),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 14),
                          Text(
                            novel.displaySynopsis,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                          if (related.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'More on Your Shelf',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 92,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: related.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 10),
                                itemBuilder: (_, i) {
                                  final r = related[i];
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => NovelDetailScreen(
                                          controller: c,
                                          novelId: r.id,
                                        ),
                                      ),
                                    ),
                                    child: SizedBox(
                                      width: 190,
                                      child: Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Row(
                                            children: [
                                              BookCover(
                                                novel: r,
                                                width: 48,
                                                height: 74,
                                                borderRadius: 6,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      r.displayTitle,
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: p.textPrimary,
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      r.author,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: p.textSecondary,
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabHeaderDelegate(
                  background: p.background,
                  child: TabBar(
                    controller: _tabCtrl,
                    labelColor: p.accent,
                    unselectedLabelColor: p.textSecondary,
                    indicatorColor: p.accent,
                    tabs: [
                      Tab(text: 'Contents (${novel.chapters.length})'),
                      Tab(text: 'Notebook (${novel.highlights.length})'),
                      Tab(text: 'Cast (${novel.characters.length})'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildChaptersTab(novel, p),
                _buildNotebookTab(novel, p),
                _buildCastTab(novel, p),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChaptersTab(Novel novel, ArcPalette p) {
    final chapters = novel.chapters;
    final query = _chapterSearch.trim().toLowerCase();
    final filtered = query.isEmpty
        ? chapters
        : chapters
            .where((ch) =>
                ch.title.toLowerCase().contains(query) ||
                '${ch.index + 1}'.contains(query))
            .toList();

    final chunkSize = 100;
    final chunkCount = (filtered.length / chunkSize).ceil().clamp(1, 999);
    final safeChunk = _selectedChunk.clamp(0, chunkCount - 1);
    final start = safeChunk * chunkSize;
    final end = (start + chunkSize).clamp(0, filtered.length);
    var slice = filtered.isEmpty ? <Chapter>[] : filtered.sublist(start, end);
    if (_reverseChapters) {
      slice = slice.reversed.toList();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() {
                    _chapterSearch = v;
                    _selectedChunk = 0;
                  }),
                  decoration: const InputDecoration(
                    hintText: 'Filter chapters…',
                    prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: () => setState(() => _reverseChapters = !_reverseChapters),
                icon: Icon(
                  _reverseChapters ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 16,
                ),
                label: Text(_reverseChapters ? 'Newest' : 'Oldest'),
              ),
            ],
          ),
        ),
        if (chunkCount > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(chunkCount, (i) {
                  final lo = i * chunkSize + 1;
                  final hi = ((i + 1) * chunkSize).clamp(lo, filtered.length);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('$lo–$hi'),
                      selected: safeChunk == i,
                      onSelected: (_) => setState(() => _selectedChunk = i),
                    ),
                  );
                }),
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            itemCount: slice.length,
            separatorBuilder: (_, _) => Divider(height: 1, color: p.border),
            itemBuilder: (_, i) {
              final ch = slice[i];
              final isCurrent = ch.index == novel.currentChapterIndex;
              final savedOffline = ch.isDownloaded && ch.content.trim().isNotEmpty;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 2),
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: isCurrent
                      ? p.accentSoft
                      : ch.isRead
                          ? p.surfaceElevated
                          : Colors.transparent,
                  child: Text(
                    '${ch.index + 1}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isCurrent
                          ? p.accent
                          : ch.isRead
                              ? p.textSecondary
                              : p.textPrimary,
                    ),
                  ),
                ),
                title: Text(
                  ch.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ch.isRead ? p.textSecondary : p.textPrimary,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  savedOffline
                      ? '${ch.wordCount} words · Saved offline'
                      : 'Tap to stream online · or download',
                  style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ch.isBookmarked)
                      Icon(Icons.bookmark, color: p.accent, size: 18),
                    if (!savedOffline && ch.sourceUrl != null)
                      IconButton(
                        tooltip: 'Save offline',
                        icon: Icon(Icons.cloud_download_outlined, color: p.accent, size: 20),
                        onPressed: () async {
                          try {
                            await widget.controller
                                .fetchRemoteChapter(novel.id, ch.index, saveOffline: true);
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Download failed: $e')),
                              );
                            }
                          }
                        },
                      )
                    else
                      Icon(Icons.offline_pin_outlined,
                          color: p.textSecondary.withValues(alpha: 0.7), size: 18),
                  ],
                ),
                onTap: () => _openReader(novel, ch.index),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNotebookTab(Novel novel, ArcPalette p) {
    if (novel.highlights.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'Tap any paragraph inside the reader to highlight passages and add notes in four colors.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: novel.highlights.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final h = novel.highlights[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: highlightColorValue(h.color, p.brightness)
                            .withValues(alpha: 1.0),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Chapter ${h.chapterIndex + 1}',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.delete_outline,
                          color: p.textSecondary, size: 18),
                      onPressed: () =>
                          widget.controller.removeHighlight(novel.id, h.id),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: highlightColorValue(h.color, p.brightness),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    h.excerpt,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontFamily: 'Georgia',
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
                if (h.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    h.note,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCastTab(Novel novel, ArcPalette p) {
    if (novel.characters.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'No characters cataloged yet for this title.',
            style: TextStyle(color: p.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: novel.characters.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final ch = novel.characters[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: p.accentSoft,
                      child: Text(
                        ch.name.substring(0, 1),
                        style: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ch.name,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(ch.role, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (ch.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(ch.description, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    DropdownButton<String>(
                      value: ch.pronoun,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'he', child: Text('Pronoun: he')),
                        DropdownMenuItem(value: 'she', child: Text('Pronoun: she')),
                        DropdownMenuItem(value: 'they', child: Text('Pronoun: they')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          widget.controller.saveCharacterPronoun(novel.id, ch.id, v);
                        }
                      },
                    ),
                    DropdownButton<String>(
                      value: widget.controller.tts.availableVoices.contains(ch.voiceLabel)
                          ? ch.voiceLabel
                          : widget.controller.tts.availableVoices.first,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: widget.controller.tts.availableVoices
                          .map((v) => DropdownMenuItem(value: v, child: Text('Voice: $v')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          widget.controller.saveCharacterVoice(novel.id, ch.id, v);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _promptFolder(Novel novel) {
    final ctrl = TextEditingController(text: novel.folderName ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Assign Folder'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'e.g. Favorites, Cultivation'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              widget.controller.updateNovelFolder(novel.id, ctrl.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openReader(Novel novel, int chapterIdx) {
    if (novel.format == BookFormat.cbz) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ComicReaderScreen(
            controller: widget.controller,
            novelId: novel.id,
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          controller: widget.controller,
          novelId: novel.id,
          initialChapterIndex: chapterIdx,
        ),
      ),
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabHeaderDelegate({required this.background, required this.child});
  final Color background;
  final Widget child;

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: background, child: child);
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.background != background || oldDelegate.child != child;
}
