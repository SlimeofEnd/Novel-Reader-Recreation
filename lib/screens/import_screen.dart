import 'package:material_ui/material_ui.dart';
import '../services/web_novel_importer.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';
import 'novel_detail_screen.dart';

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
  final _urlCtrl = TextEditingController();
  bool _loading = false;
  String? _statusError;
  String? _detectedSource;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleImport() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      setState(() => _statusError = 'Paste a web novel link first.');
      return;
    }
    setState(() {
      _loading = true;
      _statusError = null;
    });

    try {
      final novel = await widget.controller.importWebNovel(url);
      _urlCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported "${novel.title}" (${novel.chapters.length} chapter${novel.chapters.length == 1 ? '' : 's'}).',
          ),
        ),
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NovelDetailScreen(
            controller: widget.controller,
            novelId: novel.id,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _statusError =
            'Could not import this link: $e\nNote: On web browsers, sites without CORS headers block direct fetching. Android, iOS, and Windows builds fetch directly.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final c = widget.controller;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          Text(
            'Import',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Paste any novel link to save chapters offline and read aloud.',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),

          // Main URL import card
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
                            _detectedSource!,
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
                    onChanged: (v) {
                      setState(() {
                        _detectedSource = v.trim().startsWith('http')
                            ? WebNovelImporter().detectSourceName(v)
                            : null;
                        _statusError = null;
                      });
                    },
                    decoration: const InputDecoration(
                      hintText: 'https://www.royalroad.com/fiction/...',
                      prefixIcon: Icon(Icons.public),
                    ),
                  ),
                  if (_statusError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _statusError!,
                      style: const TextStyle(
                        color: Color(0xFFE07474),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _handleImport,
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(_loading ? 'Fetching chapters…' : 'Fetch & Save Offline'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
          Text(
            'Supported Source Adapters',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kSupportedSources.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 760 ? 3 : 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: MediaQuery.sizeOf(context).width >= 760 ? 2.45 : 1.55,
            ),
            itemBuilder: (context, i) {
              final s = kSupportedSources[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.domain,
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 11.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),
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

          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.privacy_tip_outlined, color: p.textSecondary, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'LumenShelf is an offline reading tool only. It stores only the links and local files you add on your device—no account required.',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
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
