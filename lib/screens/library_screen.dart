import 'package:material_ui/material_ui.dart';
import '../models/novel.dart';
import '../models/reader_settings.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';
import 'lamp_circles_screen.dart';
import 'novel_detail_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';
import 'vocab_game_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _search = '';
  String _selectedFolder = 'All';
  ReadingStatus? _statusFilter;
  bool _gridView = true;
  bool _arrangeMode = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = widget.palette;
    final allNovels = c.activeWebNovels;
    final folders = ['All', ...c.foldersFor(books: false)];

    final filtered = allNovels.where((n) {
      if (_selectedFolder != 'All' && n.folderName != _selectedFolder) {
        return false;
      }
      if (_statusFilter != null && n.status != _statusFilter) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return n.displayTitle.toLowerCase().contains(q) ||
            n.author.toLowerCase().contains(q) ||
            n.sourceName.toLowerCase().contains(q) ||
            n.genres.any((g) => g.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    final stacked = c.stackSeries(filtered);
    final hero = c.continueReadingNovel;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1200
        ? 6
        : width >= 960
            ? 5
            : width >= 660
                ? 4
                : 2;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/app_icon.jpg',
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LumenShelf',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          '${allNovels.length} offline titles · ${c.currentStreak}-day streak',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reading Circles',
                    icon: Icon(Icons.groups_outlined, color: p.textPrimary),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LampCirclesScreen(
                          controller: c,
                          palette: p,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Vocabulary Studio',
                    icon: Icon(Icons.spellcheck_outlined, color: p.textPrimary),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VocabGameScreen(
                          controller: c,
                          palette: p,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    icon: Icon(Icons.settings_outlined, color: p.textPrimary),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(
                          controller: c,
                          palette: p,
                          asStandalonePage: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search bar + arrange/view controls
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        hintText: 'Search titles, authors, genres…',
                        prefixIcon: Icon(Icons.search, color: p.textSecondary, size: 20),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: _arrangeMode ? 'Done arranging' : 'Arrange shelf',
                    style: IconButton.styleFrom(
                      backgroundColor: _arrangeMode ? p.accentSoft : p.surfaceElevated,
                      foregroundColor: _arrangeMode ? p.accent : p.textPrimary,
                    ),
                    icon: Icon(_arrangeMode ? Icons.check : Icons.swap_vert),
                    onPressed: () => setState(() => _arrangeMode = !_arrangeMode),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: _gridView ? 'List view' : 'Grid view',
                    style: IconButton.styleFrom(
                      backgroundColor: p.surfaceElevated,
                      foregroundColor: p.textPrimary,
                    ),
                    icon: Icon(_gridView ? Icons.view_list_outlined : Icons.grid_view_outlined),
                    onPressed: () => setState(() => _gridView = !_gridView),
                  ),
                ],
              ),
            ),
          ),

          // Continue reading hero card
          if (hero != null && _search.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              sliver: SliverToBoxAdapter(
                child: _ContinueHeroCard(
                  novel: hero,
                  palette: p,
                  onRead: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReaderScreen(
                        controller: c,
                        novelId: hero.id,
                      ),
                    ),
                  ),
                  onListen: () => c.playChapterWithTts(hero, hero.currentChapterIndex),
                ),
              ),
            ),

          // Folders & status chips
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            sliver: SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...folders.map((folder) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(folder),
                            selected: _selectedFolder == folder,
                            onSelected: (_) =>
                                setState(() => _selectedFolder = folder),
                          ),
                        )),
                    const SizedBox(width: 6),
                    ...ReadingStatus.values.map((st) {
                      final label = switch (st) {
                        ReadingStatus.reading => 'Reading',
                        ReadingStatus.planToRead => 'Planned',
                        ReadingStatus.completed => 'Finished',
                        ReadingStatus.paused => 'Paused',
                      };
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(label),
                          selected: _statusFilter == st,
                          onSelected: (sel) =>
                              setState(() => _statusFilter = sel ? st : null),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),

          if (stacked.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_stories_outlined,
                          size: 52, color: p.textSecondary.withValues(alpha: 0.6)),
                      const SizedBox(height: 12),
                      Text(
                        'No matching titles on your shelf',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Paste a web novel link in Import or clear your filters.',
                        style: TextStyle(color: p.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => c.setTab(NavTabId.importTab),
                        icon: const Icon(Icons.add_link),
                        label: const Text('Import Novel'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (_gridView)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = stacked[index];
                    return _ShelfGridTile(
                      item: item,
                      palette: p,
                      arrangeMode: _arrangeMode,
                      onMoveUp: () => c.moveNovelOrder(item.primaryNovel.id, -1),
                      onMoveDown: () => c.moveNovelOrder(item.primaryNovel.id, 1),
                      onTap: () => _openItem(context, item),
                    );
                  },
                  childCount: stacked.length,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.60,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              sliver: SliverList.separated(
                itemCount: stacked.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = stacked[index];
                  final n = item.primaryNovel;
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _openItem(context, item),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            BookCover(
                              novel: n,
                              width: 58,
                              height: 84,
                              borderRadius: 10,
                              showProgress: true,
                              showStackEffect: item.isStack,
                              stackCount: item.seriesNovels.length,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.isStack
                                        ? '${item.seriesTitle} (${item.seriesNovels.length} vols)'
                                        : n.displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${n.author} · ${n.sourceName}',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: p.accentSoft,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${n.unreadCount} unread',
                                          style: TextStyle(
                                            color: p.accent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${(n.progress * 100).round()}%',
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_arrangeMode) ...[
                              IconButton(
                                icon: const Icon(Icons.arrow_upward),
                                onPressed: () => c.moveNovelOrder(n.id, -1),
                              ),
                              IconButton(
                                icon: const Icon(Icons.arrow_downward),
                                onPressed: () => c.moveNovelOrder(n.id, 1),
                              ),
                            ] else
                              IconButton(
                                icon: Icon(Icons.play_circle_outline,
                                    color: p.accent),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReaderScreen(
                                      controller: c,
                                      novelId: n.id,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _openItem(BuildContext context, ShelfItem item) {
    if (item.isStack) {
      showModalBottomSheet(
        context: context,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.seriesTitle ?? 'Series Stack',
                style: TextStyle(
                  color: widget.palette.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${item.seriesNovels.length} volumes in reading order',
                style: TextStyle(color: widget.palette.textSecondary),
              ),
              const SizedBox(height: 14),
              ...item.seriesNovels.map(
                (v) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: BookCover(novel: v, width: 40, height: 58, borderRadius: 6),
                  title: Text(v.displayTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Volume ${v.seriesOrder ?? 1} · ${v.chapters.length} chapters'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NovelDetailScreen(
                          controller: widget.controller,
                          novelId: v.id,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NovelDetailScreen(
          controller: widget.controller,
          novelId: item.primaryNovel.id,
        ),
      ),
    );
  }
}

class _ContinueHeroCard extends StatelessWidget {
  const _ContinueHeroCard({
    required this.novel,
    required this.palette,
    required this.onRead,
    required this.onListen,
  });

  final Novel novel;
  final ArcPalette palette;
  final VoidCallback onRead;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final chapter = novel.currentChapter;
    final pct = (novel.progress * 100).round();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: p.surface,
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (novel.coverAsset != null || novel.coverUrl != null)
            Positioned.fill(
              child: Opacity(
                opacity: p.brightness == Brightness.dark ? 0.14 : 0.08,
                child: novel.coverAsset != null
                    ? Image.asset(novel.coverAsset!, fit: BoxFit.cover)
                    : Image.network(novel.coverUrl!, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    p.surface.withValues(alpha: 0.94),
                    Color.lerp(p.surface, p.accent, 0.12)!.withValues(alpha: 0.86),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                BookCover(
                  novel: novel,
                  width: 78,
                  height: 112,
                  borderRadius: 12,
                  showProgress: true,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'CONTINUE READING',
                            style: TextStyle(
                              color: p.accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Ch ${novel.currentChapterIndex + 1}/${novel.chapters.length} · $pct%',
                              style: TextStyle(
                                color: p.accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        novel.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chapter?.title ?? 'Chapter 1',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: novel.progress,
                          minHeight: 4,
                          backgroundColor: p.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation(p.accent),
                        ),
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: onRead,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.menu_book, size: 16),
                            label: const Text('Continue', style: TextStyle(fontSize: 13)),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: onListen,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 15, vertical: 10),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(Icons.headphones, size: 16, color: p.accent),
                            label: const Text('Listen', style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelfGridTile extends StatelessWidget {
  const _ShelfGridTile({
    required this.item,
    required this.palette,
    required this.arrangeMode,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onTap,
  });

  final ShelfItem item;
  final ArcPalette palette;
  final bool arrangeMode;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = item.primaryNovel;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                BookCover(
                  novel: n,
                  showProgress: true,
                  showStackEffect: item.isStack,
                  stackCount: item.seriesNovels.length,
                ),
                if (n.unreadCount > 0 && !arrangeMode)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${n.unreadCount}',
                        style: const TextStyle(
                          color: Color(0xFF1A140B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                if (arrangeMode)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniCircleBtn(icon: Icons.chevron_left, onTap: onMoveUp),
                        _MiniCircleBtn(icon: Icons.chevron_right, onTap: onMoveDown),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.isStack ? (item.seriesTitle ?? n.displayTitle) : n.displayTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.isStack
                ? '${item.seriesNovels.length} volumes'
                : n.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCircleBtn extends StatelessWidget {
  const _MiniCircleBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.72),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}
