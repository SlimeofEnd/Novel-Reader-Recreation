import 'package:material_ui/material_ui.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class ComicReaderScreen extends StatefulWidget {
  const ComicReaderScreen({
    super.key,
    required this.controller,
    required this.novelId,
  });

  final AppController controller;
  final String novelId;

  @override
  State<ComicReaderScreen> createState() => _ComicReaderScreenState();
}

class _ComicReaderScreenState extends State<ComicReaderScreen> {
  bool _webtoonMode = false;
  bool _rtl = true;
  int _pageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p = ArcPalette.fromSettings(widget.controller.settings);
    final novel = widget.controller.findNovel(widget.novelId);
    final chapter = novel?.chapters.firstOrNull;
    final pageCount = chapter?.comicPagesBase64?.length ?? 0;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.85),
        foregroundColor: Colors.white,
        title: Text(novel?.displayTitle ?? 'Comic'),
        actions: [
          IconButton(
            tooltip: _rtl ? 'Manga (RTL)' : 'Comic (LTR)',
            icon: Icon(_rtl ? Icons.format_textdirection_r_to_l : Icons.format_textdirection_l_to_r),
            onPressed: () => setState(() => _rtl = !_rtl),
          ),
          IconButton(
            tooltip: _webtoonMode ? 'Paged mode' : 'Webtoon scroll',
            icon: Icon(_webtoonMode ? Icons.view_carousel_outlined : Icons.view_day_outlined),
            onPressed: () => setState(() => _webtoonMode = !_webtoonMode),
          ),
        ],
      ),
      body: pageCount == 0
          ? Center(
              child: Text(
                'No image pages in this comic archive.',
                style: TextStyle(color: p.textSecondary),
              ),
            )
          : _webtoonMode
              ? ListView.builder(
                  itemCount: pageCount,
                  itemBuilder: (_, i) {
                    final bytes = chapter!.decodeComicPage(i);
                    if (bytes == null) return const SizedBox.shrink();
                    return Image.memory(bytes, fit: BoxFit.fitWidth);
                  },
                )
              : Stack(
                  children: [
                    PageView.builder(
                      reverse: _rtl,
                      itemCount: pageCount,
                      onPageChanged: (i) => setState(() => _pageIndex = i),
                      itemBuilder: (_, i) {
                        final bytes = chapter!.decodeComicPage(i);
                        if (bytes == null) return const SizedBox.shrink();
                        return InteractiveViewer(
                          child: Center(
                            child: Image.memory(bytes, fit: BoxFit.contain),
                          ),
                        );
                      },
                    ),
                    Positioned(
                      bottom: 18,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Page ${_pageIndex + 1} / $pageCount · ${_rtl ? "RTL" : "LTR"}',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
