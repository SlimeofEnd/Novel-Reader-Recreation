import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/study_models.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';
import 'novel_detail_screen.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  bool _importing = false;
  String? _selectedFolder;

  Future<void> _pickFiles() async {
    setState(() => _importing = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['epub', 'txt', 'md', 'cbz', 'pdf', 'zip'],
      );
      if (files.isEmpty) return;

      int imported = 0;
      for (final file in files) {
        final bytes = await file.readAsBytes();
        await widget.controller.importLocalFile(
          fileName: file.name,
          bytes: bytes,
          folderName: _selectedFolder,
        );
        imported++;
      }

      if (mounted && imported > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $imported file${imported == 1 ? '' : 's'} to Books.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _openOpdsSheet() {
    final urlCtrl = TextEditingController(text: 'https://standardebooks.org/opds/all');
    List<OpdsEntry> entries = [];
    bool loading = false;
    String? error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connect OPDS Library',
                    style: TextStyle(
                      color: widget.palette.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Browse Calibre, Komga, Kavita, or public Atom/OPDS feeds.',
                    style: TextStyle(color: widget.palette.textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: urlCtrl,
                          decoration: const InputDecoration(
                            hintText: 'https://your-server/opds',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: loading
                            ? null
                            : () async {
                                setSheetState(() {
                                  loading = true;
                                  error = null;
                                });
                                try {
                                  final list = await widget.controller.opdsService
                                      .fetchFeed(urlCtrl.text);
                                  setSheetState(() => entries = list);
                                } catch (e) {
                                  setSheetState(() => error =
                                      'Could not reach OPDS feed ($e). On web browsers, remote servers must allow CORS.');
                                } finally {
                                  setSheetState(() => loading = false);
                                }
                              },
                        child: const Text('Load'),
                      ),
                    ],
                  ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator(),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        error!,
                        style: const TextStyle(color: Color(0xFFE07474), fontSize: 12.5),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: entries.isEmpty
                        ? Center(
                            child: Text(
                              'Enter an OPDS Atom URL and tap Load.',
                              style: TextStyle(color: widget.palette.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: entries.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final e = entries[i];
                              return ListTile(
                                leading: Icon(
                                  e.isCatalog ? Icons.folder_outlined : Icons.book_outlined,
                                  color: widget.palette.accent,
                                ),
                                title: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(e.author, maxLines: 1),
                                trailing: TextButton(
                                  onPressed: () async {
                                    if (e.isCatalog) {
                                      urlCtrl.text = e.linkUrl;
                                      setSheetState(() => loading = true);
                                      try {
                                        final nested = await widget.controller.opdsService
                                            .fetchFeed(e.linkUrl);
                                        setSheetState(() => entries = nested);
                                      } catch (err) {
                                        setSheetState(() => error = err.toString());
                                      } finally {
                                        setSheetState(() => loading = false);
                                      }
                                    } else {
                                      try {
                                        await widget.controller.importWebNovel(e.linkUrl);
                                        if (ctx.mounted) {
                                          Navigator.pop(ctx);
                                        }
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Added "${e.title}".')),
                                          );
                                        }
                                      } catch (err) {
                                        setSheetState(() => error = err.toString());
                                      }
                                    }
                                  },
                                  child: Text(e.isCatalog ? 'Open' : 'Add'),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = widget.palette;
    final books = c.activeBooks;
    final folders = c.foldersFor(books: true);
    final visible = _selectedFolder == null
        ? books
        : books.where((b) => b.folderName == _selectedFolder).toList();
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 1100 ? 5 : width >= 720 ? 4 : 2;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Books',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'EPUB, TXT, PDF & CBZ comics stored locally',
                          style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openOpdsSheet,
                    icon: const Icon(Icons.dns_outlined, size: 17),
                    label: const Text('OPDS'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _importing ? null : _pickFiles,
                    icon: _importing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file, size: 17),
                    label: const Text('Import'),
                  ),
                ],
              ),
            ),
          ),

          if (folders.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _selectedFolder == null,
                      onSelected: (_) => setState(() => _selectedFolder = null),
                    ),
                    ...folders.map((f) => ChoiceChip(
                          label: Text(f),
                          selected: _selectedFolder == f,
                          onSelected: (_) => setState(() => _selectedFolder = f),
                        )),
                  ],
                ),
              ),
            ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.folder_copy_outlined, color: p.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Multi-file import queues EPUB, TXT, PDF, and CBZ archives together. Re-importing a book keeps your reading place.',
                        style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.library_books_outlined,
                          size: 50, color: p.textSecondary.withValues(alpha: 0.6)),
                      const SizedBox(height: 12),
                      Text(
                        'Your local bookshelf is empty',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _pickFiles,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Choose EPUB / TXT / CBZ'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final b = visible[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NovelDetailScreen(
                            controller: c,
                            novelId: b.id,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: BookCover(
                              novel: b,
                              showProgress: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            b.displayTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${b.format.name.toUpperCase()} · ${b.chapters.length} ch',
                            style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: visible.length,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.60,
                ),
              ),
            ),

          // Public classics shelf to quickly add offline EPUB samples
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Public Classics',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 196,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: c.classicsCatalog.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) {
                        final classic = c.classicsCatalog[i];
                        final alreadyAdded = c.novels
                            .any((n) => n.id == classic.id && !n.isRemoved);
                        return SizedBox(
                          width: 118,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: BookCover(novel: classic, borderRadius: 10),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                classic.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                width: double.infinity,
                                height: 28,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: alreadyAdded
                                      ? null
                                      : () {
                                          c.addClassicToLibrary(classic);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Added "${classic.title}"'),
                                            ),
                                          );
                                        },
                                  child: Text(alreadyAdded ? 'Added' : 'Add'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
