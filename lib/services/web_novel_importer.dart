import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/novel.dart';

class SourceAdapterInfo {
  const SourceAdapterInfo({
    required this.name,
    required this.domain,
    required this.description,
    required this.exampleUrl,
  });

  final String name;
  final String domain;
  final String description;
  final String exampleUrl;
}

const List<SourceAdapterInfo> kSupportedSources = [
  SourceAdapterInfo(
    name: 'Royal Road',
    domain: 'royalroad.com',
    description: 'Progression fantasy, LitRPG & original English web serials',
    exampleUrl: 'https://www.royalroad.com/fiction/...',
  ),
  SourceAdapterInfo(
    name: 'Scribble Hub',
    domain: 'scribblehub.com',
    description: 'Isekai, fantasy, romance & community serials',
    exampleUrl: 'https://www.scribblehub.com/series/...',
  ),
  SourceAdapterInfo(
    name: 'Archive of Our Own',
    domain: 'archiveofourown.org',
    description: 'Works, series & multi-chapter fiction',
    exampleUrl: 'https://archiveofourown.org/works/...',
  ),
  SourceAdapterInfo(
    name: 'NovelFull / Light Novel',
    domain: 'novelfull.com',
    description: 'Translated web novels & light novel mirrors',
    exampleUrl: 'https://novelfull.com/...',
  ),
  SourceAdapterInfo(
    name: 'Project Gutenberg',
    domain: 'gutenberg.org',
    description: 'Public-domain classics in HTML or plain text',
    exampleUrl: 'https://www.gutenberg.org/ebooks/...',
  ),
  SourceAdapterInfo(
    name: 'Generic Web Page',
    domain: 'any site',
    description: 'Smart chapter & article extractor for any readable link',
    exampleUrl: 'https://example.com/story',
  ),
];

class WebNovelImporter {
  final _uuid = const Uuid();
  final http.Client _client;

  WebNovelImporter({http.Client? client}) : _client = client ?? http.Client();

  String detectSourceName(String url) {
    final lower = url.toLowerCase();
    for (final s in kSupportedSources) {
      if (s.domain != 'any site' && lower.contains(s.domain)) {
        return s.name;
      }
    }
    final uri = Uri.tryParse(url);
    return uri?.host.replaceFirst('www.', '') ?? 'Web Link';
  }

  Future<Novel> importFromUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.host.contains('.')) {
      throw const FormatException(
        'Please paste a valid http:// or https:// novel link.',
      );
    }

    final response = await _client.get(
      uri,
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (compatible; LumenShelf/1.0; +offline-reader)',
        'Accept': 'text/html,application/xhtml+xml,text/plain;q=0.9',
      },
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server returned HTTP ${response.statusCode}.');
    }

    final body = response.body;
    final contentType = response.headers['content-type'] ?? '';
    final sourceName = detectSourceName(trimmed);

    if (contentType.contains('text/plain') && !body.contains('<html')) {
      return _buildFromPlainText(trimmed, sourceName, body);
    }

    final doc = html_parser.parse(body);
    return parseDocument(doc, uri, sourceName);
  }

  Novel parseDocument(dom.Document doc, Uri uri, String sourceName) {
    String? pickText(List<String> selectors) {
      for (final sel in selectors) {
        final el = doc.querySelector(sel);
        final text = el?.text.trim();
        if (text != null && text.isNotEmpty) return text;
      }
      return null;
    }

    final title = pickText([
          'meta[property="og:title"]',
          'h1.font-white', // Royal Road
          '.fic_title', // Scribble Hub
          'h2.title', // AO3
          'h3.title', // NovelFull
          'h1',
        ]) ??
        doc
            .querySelector('meta[property="og:title"]')
            ?.attributes['content']
            ?.trim() ??
        doc.querySelector('title')?.text.trim() ??
        uri.host;

    final author = pickText([
          'h4.font-white a', // Royal Road
          '.auth_name_fic', // Scribble Hub
          'a[rel="author"]', // AO3
          '.info a[href*="author"]', // NovelFull
          'meta[name="author"]',
        ]) ??
        doc.querySelector('meta[name="author"]')?.attributes['content']?.trim() ??
        'Unknown Author';

    final synopsis = doc
            .querySelector('meta[property="og:description"]')
            ?.attributes['content']
            ?.trim() ??
        pickText([
          '.description .hidden-content', // Royal Road
          '.wi_fic_desc', // Scribble Hub
          '.summary blockquote', // AO3
          '.desc-text', // NovelFull
          'meta[name="description"]',
        ]) ??
        'Imported from $sourceName for offline reading.';

    final coverUrl = doc
        .querySelector('meta[property="og:image"]')
        ?.attributes['content']
        ?.trim();

    // Extract chapter links if it's a TOC page
    final chapterLinks = <({String title, String url})>[];
    final seenUrls = <String>{};
    final candidateAnchors = doc.querySelectorAll(
      '#chapters tbody tr a, .toc_ol a, .chapter-list a, ol.chapter.index a, a[href*="chapter"], a[href*="chap"]',
    );
    for (final a in candidateAnchors) {
      final href = a.attributes['href']?.trim();
      final text = a.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (href == null || href.isEmpty || text.isEmpty) continue;
      final resolved = uri.resolve(href).toString();
      if (seenUrls.add(resolved)) {
        chapterLinks.add((title: text, url: resolved));
      }
      if (chapterLinks.length >= 200) break;
    }

    // Extract main readable body for single-chapter / article fallback
    final mainContentEl = doc.querySelector(
      '.chapter-inner, .chp_raw, #chr-content, #chapter-content, article, main, #chapters',
    );
    final paragraphs = (mainContentEl ?? doc.body)
            ?.querySelectorAll('p')
            .map((p) => p.text.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((t) => t.length > 15)
            .toList() ??
        const [];

    final chapters = <Chapter>[];
    if (paragraphs.isNotEmpty) {
      chapters.add(
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: chapterLinks.isEmpty ? 'Chapter 1' : 'Overview / Chapter 1',
          content: paragraphs.join('\n\n'),
          sourceUrl: uri.toString(),
          isDownloaded: true,
        ),
      );
    }

    for (final link in chapterLinks) {
      if (chapters.isNotEmpty && link.url == uri.toString()) continue;
      chapters.add(
        Chapter(
          id: _uuid.v4(),
          index: chapters.length,
          title: link.title,
          content:
              'Tap "Fetch Chapter" in the reader or chapter menu to download this chapter for offline reading.\n\nSource: ${link.url}',
          sourceUrl: link.url,
          isDownloaded: false,
        ),
      );
    }

    if (chapters.isEmpty) {
      chapters.add(
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Chapter 1',
          content:
              'No readable paragraphs were found on this page. It may require JavaScript rendering or login.',
          sourceUrl: uri.toString(),
          isDownloaded: true,
        ),
      );
    }

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: author,
      synopsis: synopsis,
      coverUrl: (coverUrl != null && coverUrl.startsWith('http')) ? coverUrl : null,
      coverColorHex: 0xFF28384A,
      sourceName: sourceName,
      sourceUrl: uri.toString(),
      format: BookFormat.webNovel,
      status: ReadingStatus.reading,
      genres: const ['Imported', 'Web Novel'],
      chapters: chapters,
    );
  }

  Future<String> fetchChapterContent(String url) async {
    final uri = Uri.parse(url);
    final res = await _client.get(uri, headers: const {
      'User-Agent':
          'Mozilla/5.0 (compatible; LumenShelf/1.0; +offline-reader)',
    }).timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode} while fetching chapter.');
    }
    final doc = html_parser.parse(res.body);
    final container = doc.querySelector(
      '.chapter-inner, .chp_raw, #chr-content, #chapter-content, .userstuff, article, main',
    );
    final paras = (container ?? doc.body)
            ?.querySelectorAll('p')
            .map((p) => p.text.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((t) => t.isNotEmpty)
            .toList() ??
        const [];
    if (paras.isEmpty) {
      throw Exception('Could not extract chapter paragraphs from page.');
    }
    return paras.join('\n\n');
  }

  Novel _buildFromPlainText(String url, String sourceName, String body) {
    final name = Uri.parse(url).pathSegments.isNotEmpty
        ? Uri.parse(url).pathSegments.last.replaceAll('.txt', '')
        : sourceName;
    final clean = body.replaceAll('\r\n', '\n').trim();
    return Novel(
      id: _uuid.v4(),
      title: name.isEmpty ? 'Imported Text' : name,
      author: sourceName,
      synopsis: 'Plain-text novel imported from $url.',
      sourceName: sourceName,
      sourceUrl: url,
      format: BookFormat.webNovel,
      chapters: [
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Chapter 1',
          content: clean,
          sourceUrl: url,
          isDownloaded: true,
        ),
      ],
    );
  }
}
