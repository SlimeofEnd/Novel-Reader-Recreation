import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/novel.dart';
import '../services/web_novel_importer.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';
import 'novel_detail_screen.dart';
import 'reader_screen.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  int _mode = 0; // 0 = Paste Link, 1 = Search, 2 = Directory
  final _urlCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _dirFilterCtrl = TextEditingController();

  bool _loadingPreview = false;
  Novel? _previewNovel;
  String? _statusError;
  CommunitySource? _detectedSource;

  late CommunitySource _searchSource;
  bool _searching = false;
  String? _searchError;
  List<ScrapedSearchResult> _searchResults = [];

  String _langFilter = 'all';

  @override
  void initState() {
    super.initState();
    _searchSource = kAllSources.firstWhere(
      (s) => s.host == 'gutenberg.org',
      orElse: () => kAllSources.first,
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _searchCtrl.dispose();
    _dirFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _previewUrl([String? overrideUrl]) async {
    final url = (overrideUrl ?? _urlCtrl.text).trim();
    if (overrideUrl != null) {
      _urlCtrl.text = overrideUrl;
      _detectedSource = findSourceForUrl(overrideUrl);
    }
    if (url.isEmpty) {
      setState(() => _statusError = 'Paste a web novel URL first.');
      return;
    }

    setState(() {
      _loadingPreview = true;
      _statusError = null;
      _previewNovel = null;
    });

    try {
      final scraped = await widget.controller.previewNovelFromUrl(url);
      if (mounted) {
        setState(() => _previewNovel = scraped);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loadingPreview = false);
    }
  }

  Future<void> _addPreview(Novel novel, {bool openReader = false, bool downloadFirst10 = false}) async {
    final saved = await widget.controller.addScrapedNovel(novel);
    if (!mounted) return;
    setState(() {
      _previewNovel = null;
      _urlCtrl.clear();
      _detectedSource = null;
    });

    if (downloadFirst10) {
      widget.controller.downloadBatch(saved.id, maxCount: 10);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added "${saved.displayTitle}" (${saved.chapters.length} ch${saved.downloadedCount > 0 ? ", ${saved.downloadedCount} offline" : ", ready to read online"}).',
        ),
      ),
    );

    if (openReader) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReaderScreen(
            controller: widget.controller,
            novelId: saved.id,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NovelDetailScreen(
            controller: widget.controller,
            novelId: saved.id,
          ),
        ),
      );
    }
  }

  Future<void> _runSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _searchError = null;
      _searchResults = [];
    });
    try {
      final hits = await widget.controller.searchSource(_searchSource, q);
      if (mounted) {
        setState(() {
          _searchResults = hits;
          if (hits.isEmpty) {
            _searchError = 'No matches returned from ${_searchSource.name}. Try another keyword or paste the novel URL directly.';
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _searchError = e.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      '${kAllSources.length} sources · stream online or save chapters offline',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '7 Languages',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, icon: Icon(Icons.link, size: 16), label: Text('Paste Link')),
              ButtonSegment(value: 1, icon: Icon(Icons.search, size: 16), label: Text('Search')),
              ButtonSegment(value: 2, icon: Icon(Icons.public, size: 16), label: Text('Directory')),
            ],
            selected: {_mode},
            onSelectionChanged: (sel) => setState(() => _mode = sel.first),
          ),
          const SizedBox(height: 16),

          if (_mode == 0) _buildPasteLinkView(p),
          if (_mode == 1) _buildSearchView(p),
          if (_mode == 2) _buildDirectoryView(p),
        ],
      ),
    );
  }

  Widget _buildPasteLinkView(ArcPalette p) {
    final c = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.link_rounded, color: p.accent),
                    const SizedBox(width: 8),
                    Text(
                      'Paste Novel URL',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (_detectedSource != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_detectedSource!.name} · ${_detectedSource!.language.toUpperCase()}',
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  onSubmitted: (_) => _previewUrl(),
                  onChanged: (v) {
                    setState(() {
                      _detectedSource = v.trim().startsWith('http')
                          ? findSourceForUrl(v)
                          : null;
                      _statusError = null;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'https://www.royalroad.com/fiction/... or any source URL',
                    prefixIcon: const Icon(Icons.public),
                    suffixIcon: _urlCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setState(() {
                              _urlCtrl.clear();
                              _detectedSource = null;
                              _previewNovel = null;
                              _statusError = null;
                            }),
                          )
                        : null,
                  ),
                ),
                if (_statusError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD65A5A).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD65A5A).withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      _statusError!,
                      style: const TextStyle(color: Color(0xFFE88686), fontSize: 12.2, height: 1.4),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _loadingPreview ? null : () => _previewUrl(),
                    icon: _loadingPreview
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.travel_explore),
                    label: Text(_loadingPreview ? 'Scraping metadata & chapters…' : 'Scrape & Preview'),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Text('Quick test:', style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Gutenberg #1342', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => _previewUrl('https://www.gutenberg.org/ebooks/1342'),
                    ),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Syosetu Sample', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => _previewUrl('https://ncode.syosetu.com/n9669bk/'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (_previewNovel != null) ...[
          const SizedBox(height: 16),
          _ScrapedPreviewCard(
            novel: _previewNovel!,
            palette: p,
            onReadOnline: () => _addPreview(_previewNovel!, openReader: true),
            onAddToShelf: () => _addPreview(_previewNovel!),
            onAddAndDownload: () => _addPreview(_previewNovel!, downloadFirst10: true),
          ),
        ],

        const SizedBox(height: 22),
        Text(
          'Built-in Public Classics',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        ...c.classicsCatalog.map((classic) {
          final added = c.novels.any((n) => n.id == classic.id && !n.isRemoved);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(10),
                leading: BookCover(novel: classic, width: 46, height: 68, borderRadius: 8),
                title: Text(
                  classic.title,
                  style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  classic.synopsis,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                trailing: FilledButton.tonal(
                  onPressed: added
                      ? null
                      : () {
                          c.addClassicToLibrary(classic);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added "${classic.title}"')),
                          );
                        },
                  child: Text(added ? 'Saved' : 'Add'),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSearchView(ArcPalette p) {
    final searchable = kAllSources.where((s) => s.supportsSearch).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Source:', style: TextStyle(color: p.textSecondary, fontSize: 13)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButton<CommunitySource>(
                        value: _searchSource,
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        items: searchable
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text('${s.name} (${s.language.toUpperCase()})',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (s) {
                          if (s != null) setState(() => _searchSource = s);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onSubmitted: (_) => _runSearch(),
                        decoration: InputDecoration(
                          hintText: 'Search ${_searchSource.name}…',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _searching ? null : _runSearch,
                      child: _searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Search'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_searchError != null) ...[
          const SizedBox(height: 12),
          Text(_searchError!, style: const TextStyle(color: Color(0xFFE88686), fontSize: 12.5)),
        ],
        const SizedBox(height: 14),
        if (_searchResults.isEmpty && !_searching && _searchError == null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                'Pick any source above and search by title or keyword to scrape results live.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textSecondary),
              ),
            ),
          )
        else
          ..._searchResults.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(10),
                    leading: r.coverUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              r.coverUrl!,
                              width: 44,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _miniFallbackIcon(p),
                            ),
                          )
                        : _miniFallbackIcon(p),
                    title: Text(
                      r.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${r.author ?? r.sourceName} · ${r.sourceName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        setState(() => _mode = 0);
                        _previewUrl(r.url);
                      },
                      child: const Text('Scrape'),
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _miniFallbackIcon(ArcPalette p) => Container(
        width: 44,
        height: 64,
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.auto_stories_outlined, color: p.accent, size: 20),
      );

  Widget _buildDirectoryView(ArcPalette p) {
    final filter = _dirFilterCtrl.text.trim().toLowerCase();
    final langs = ['all', 'en', 'ar', 'fr', 'id', 'ja', 'ru', 'multi'];
    final list = kAllSources.where((s) {
      if (_langFilter != 'all' && s.language != _langFilter) return false;
      if (filter.isEmpty) return true;
      return s.name.toLowerCase().contains(filter) ||
          s.host.toLowerCase().contains(filter) ||
          s.tags.any((t) => t.toLowerCase().contains(filter));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _dirFilterCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Filter 43 sources by name, host, or genre…',
            prefixIcon: Icon(Icons.filter_list),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: langs.map((lang) {
              final label = lang == 'all'
                  ? 'All (${kAllSources.length})'
                  : lang.toUpperCase();
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _langFilter == lang,
                  onSelected: (_) => setState(() => _langFilter = lang),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.sizeOf(context).width >= 900
                ? 3
                : MediaQuery.sizeOf(context).width >= 600
                    ? 2
                    : 1,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: MediaQuery.sizeOf(context).width >= 600 ? 2.25 : 2.8,
          ),
          itemBuilder: (_, i) {
            final s = list[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                '${s.host}${s.estimatedNovels != null ? " · ${s.estimatedNovels}" : ""}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.textSecondary, fontSize: 11.2),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.language.toUpperCase(),
                            style: TextStyle(
                              color: p.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.tags.take(3).join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.textSecondary, fontSize: 11),
                          ),
                        ),
                        if (s.supportsSearch)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => setState(() {
                              _searchSource = s;
                              _mode = 1;
                            }),
                            child: const Text('Search', style: TextStyle(fontSize: 12)),
                          ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Open website',
                          icon: Icon(Icons.open_in_new, size: 16, color: p.textSecondary),
                          onPressed: () => launchUrl(
                            Uri.parse(s.baseUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ScrapedPreviewCard extends StatelessWidget {
  const _ScrapedPreviewCard({
    required this.novel,
    required this.palette,
    required this.onReadOnline,
    required this.onAddToShelf,
    required this.onAddAndDownload,
  });

  final Novel novel;
  final ArcPalette palette;
  final VoidCallback onReadOnline;
  final VoidCallback onAddToShelf;
  final VoidCallback onAddAndDownload;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final onlineCount = novel.chapters.where((c) => !c.isDownloaded).length;
    return Card(
      color: p.surfaceElevated,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(novel: novel, width: 78, height: 116, borderRadius: 10),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SCRAPED PREVIEW',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        novel.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${novel.author} · ${novel.sourceName}',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${novel.chapters.length} chapters detected'
                        '${onlineCount > 0 ? " ($onlineCount streamable online)" : " (saved offline)"}',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              novel.synopsis,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.textSecondary, fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onReadOnline,
                  icon: const Icon(Icons.menu_book, size: 16),
                  label: const Text('Read Online Now'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onAddToShelf,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: const Text('Add to Shelf'),
                ),
                if (onlineCount > 0)
                  OutlinedButton.icon(
                    onPressed: onAddAndDownload,
                    icon: const Icon(Icons.download, size: 16),
                    label: const Text('Save First 10'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
