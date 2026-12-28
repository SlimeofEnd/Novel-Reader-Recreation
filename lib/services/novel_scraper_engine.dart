import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../data/community_sources.dart';
import '../models/novel.dart';

enum ScraperErrorKind {
  invalidUrl,
  blocked,
  notFound,
  timeout,
  cors,
  emptyContent,
  network,
}

class ScraperException implements Exception {
  const ScraperException(this.kind, this.message, {this.statusCode});

  final ScraperErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NovelScraperEngine {
  NovelScraperEngine({http.Client? client, this.corsProxyUrl = ''})
      : _client = client ?? http.Client();

  final http.Client _client;
  final _uuid = const Uuid();
  String corsProxyUrl;

  static const _browserHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9,ar;q=0.8,fr;q=0.7,id;q=0.7,ja;q=0.6,ru;q=0.6',
    'Cache-Control': 'no-cache',
  };

  Uri _effectiveUri(Uri target) {
    final proxy = corsProxyUrl.trim();
    if (proxy.isEmpty) return target;
    if (proxy.contains('{url}')) {
      return Uri.parse(proxy.replaceAll('{url}', Uri.encodeComponent(target.toString())));
    }
    final base = proxy.endsWith('/') ? proxy : '$proxy/';
    return Uri.parse('$base${target.toString()}');
  }

  Future<http.Response> _get(Uri uri, {Map<String, String>? extraHeaders, Duration? timeout}) async {
    try {
      final headers = <String, String>{
        if (!kIsWeb) ..._browserHeaders,
        ...?extraHeaders,
      };
      final res = await _client
          .get(_effectiveUri(uri), headers: headers)
          .timeout(timeout ?? const Duration(seconds: 18));
      _checkStatus(res, uri);
      return res;
    } on ScraperException {
      rethrow;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('timeout')) {
        throw ScraperException(
          ScraperErrorKind.timeout,
          'Timed out waiting for ${uri.host}. Try again or check your connection.',
        );
      }
      if (kIsWeb && (msg.contains('xmlhttprequest') || msg.contains('failed to fetch') || msg.contains('cors'))) {
        throw ScraperException(
          ScraperErrorKind.cors,
          'Browser blocked direct access to ${uri.host} (CORS). Use the Android/Windows app or configure a CORS proxy in Settings.',
        );
      }
      throw ScraperException(
        ScraperErrorKind.network,
        'Could not reach ${uri.host}: $e',
      );
    }
  }

  Future<http.Response> _post(
    Uri uri, {
    required Map<String, String> body,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final headers = <String, String>{
        if (!kIsWeb) ..._browserHeaders,
        'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
        'X-Requested-With': 'XMLHttpRequest',
        ...?extraHeaders,
      };
      final res = await _client
          .post(_effectiveUri(uri), headers: headers, body: body)
          .timeout(const Duration(seconds: 18));
      _checkStatus(res, uri);
      return res;
    } on ScraperException {
      rethrow;
    } catch (e) {
      throw ScraperException(ScraperErrorKind.network, 'Request failed for ${uri.host}: $e');
    }
  }

  void _checkStatus(http.Response res, Uri uri) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    if (res.statusCode == 403 || res.statusCode == 429 || res.statusCode == 503) {
      throw ScraperException(
        ScraperErrorKind.blocked,
        '${uri.host} blocked automated access (HTTP ${res.statusCode}). Some sites require bot verification or browser cookies.',
        statusCode: res.statusCode,
      );
    }
    if (res.statusCode == 404) {
      throw ScraperException(
        ScraperErrorKind.notFound,
        'Page not found on ${uri.host} (HTTP 404). Check the URL.',
        statusCode: 404,
      );
    }
    throw ScraperException(
      ScraperErrorKind.network,
      '${uri.host} returned HTTP ${res.statusCode}.',
      statusCode: res.statusCode,
    );
  }

  String _decodeHtml(http.Response res) {
    // Always prefer UTF-8 decoding over http's latin1 default when charset is omitted
    final contentType = (res.headers['content-type'] ?? '').toLowerCase();
    final bytes = res.bodyBytes;
    if (contentType.contains('utf-8') || contentType.contains('utf8')) {
      return utf8.decode(bytes, allowMalformed: true);
    }
    final sniff = utf8.decode(bytes.take(2048).toList(), allowMalformed: true).toLowerCase();
    if (sniff.contains('charset=utf-8') || sniff.contains('charset="utf-8"')) {
      return utf8.decode(bytes, allowMalformed: true);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Normalizes URLs for sites needing canonical view params (e.g. AO3 adult view).
  Uri _normalizeNovelUri(Uri uri, CommunitySource? source) {
    if (source?.family == ScraperFamily.ao3 && !uri.queryParameters.containsKey('view_adult')) {
      final qp = Map<String, String>.from(uri.queryParameters)..['view_adult'] = 'true';
      return uri.replace(queryParameters: qp);
    }
    return uri;
  }

  /// Scrapes metadata + Table of Contents from ANY supported or generic novel URL.
  /// Chapters stay online-ready (streamed on open) unless user downloads them offline.
  Future<Novel> scrapeNovel(String rawUrl, {int maxTocPages = 8}) async {
    final trimmed = rawUrl.trim();
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme || !parsed.host.contains('.')) {
      throw const ScraperException(
        ScraperErrorKind.invalidUrl,
        'Please paste a valid http:// or https:// novel link.',
      );
    }

    final source = findSourceForUrl(trimmed);
    final uri = _normalizeNovelUri(parsed, source);

    // Special fast path for Project Gutenberg ebook pages or plain-text URLs
    if (source?.family == ScraperFamily.projectGutenberg) {
      final gutenbergNovel = await _scrapeProjectGutenberg(uri);
      if (gutenbergNovel != null) return gutenbergNovel;
    }

    final res = await _get(uri);
    final contentType = (res.headers['content-type'] ?? '').toLowerCase();
    final body = _decodeHtml(res);

    if (contentType.contains('text/plain') && !body.contains('<html')) {
      return _buildFromPlainText(uri, source?.name ?? uri.host, body, source?.language ?? 'en');
    }

    final doc = html_parser.parse(body);

    // Handle AJAX / paginated TOC enrichment per engine family
    final novel = parseNovelDocument(doc, uri, source);

    // Family-specific AJAX / multi-page chapter discovery
    try {
      if (source?.family == ScraperFamily.novelFull) {
        final ajaxChapters = await _fetchNovelFullAjaxChapters(doc, uri);
        if (ajaxChapters.length > novel.chapters.length) {
          novel.chapters = ajaxChapters;
        }
      } else if (source?.family == ScraperFamily.freeWebNovel) {
        final ajaxChapters = await _fetchFreeWebNovelAjaxChapters(doc, uri);
        if (ajaxChapters.length > novel.chapters.length) {
          novel.chapters = ajaxChapters;
        }
      } else if (source?.family == ScraperFamily.scribbleHub) {
        final ajaxChapters = await _fetchScribbleHubAllChapters(doc, uri);
        if (ajaxChapters.length > novel.chapters.length) {
          novel.chapters = ajaxChapters;
        }
      } else if (source?.family == ScraperFamily.madaraWp) {
        final ajaxChapters = await _fetchMadaraAjaxChapters(uri);
        if (ajaxChapters.length > novel.chapters.length) {
          novel.chapters = ajaxChapters;
        }
      } else if (source?.family == ScraperFamily.syosetu) {
        final more = await _fetchSyosetuPaginatedChapters(doc, uri, maxPages: maxTocPages);
        if (more.length > novel.chapters.length) {
          novel.chapters = more;
        }
      }
    } catch (_) {
      // Non-fatal: keep initial HTML TOC if AJAX endpoint is blocked/unavailable
    }

    novel.tocComplete = novel.chapters.isNotEmpty;
    return novel;
  }

  /// Pure HTML parser (unit-testable offline without HTTP).
  Novel parseNovelDocument(dom.Document doc, Uri uri, CommunitySource? source) {
    final family = source?.family ?? ScraperFamily.generic;
    final sourceName = source?.name ?? uri.host.replaceFirst('www.', '');
    final language = source?.language ?? 'en';

    // Try Next.js __NEXT_DATA__ JSON for WTR-Lab / modern React SSR novel sites
    if (family == ScraperFamily.wtrLab) {
      final wtr = _parseWtrLabNextData(doc, uri, sourceName, language);
      if (wtr != null) return wtr;
    }

    final jsonLd = _extractJsonLd(doc);

    final title = _cleanTitle(_pickMetaOrText(doc, [
          'h1.font-white', // Royal Road
          '.fic_title', // ScribbleHub
          'h1.tit', // FreeWebNovel / LibRead
          '.novel-title', // FanMTL / WuxiaSpot
          '.post-title h1', // Madara
          'h1.entry-title', // LightNovelWP / WordPress
          '.p-novel__title', // Syosetu (modern)
          'p.novel_title', // Syosetu (legacy)
          'h2.title', // AO3
          'h3.title', // NovelFull
          '.name h1', // NovelBuddy
          '.inform-title', // Chireads
          'h1',
        ], metaKeys: ['og:title', 'twitter:title']) ??
        jsonLd['name'] ??
        doc.querySelector('title')?.text ??
        uri.host);

    final author = _cleanAuthor(_pickMetaOrText(doc, [
          'h4.font-white a', // Royal Road
          '.auth_name_fic', // ScribbleHub
          '.author a', // FanMTL / NovelFull / WuxiaSpot
          '.author-content a', // Madara
          '.p-novel__author a', // Syosetu modern
          '.p-novel__author',
          '.novel_writername a', // Syosetu legacy
          'a[rel="author"]', // AO3
          '.info a[href*="author"]', // NovelFull
          '.meta a[href*="author"]', // NovelBuddy
          '.spe a[href*="author"]', // LightNovelWP
          '.inform-inform-txt', // Chireads
        ], metaKeys: ['author', 'article:author']) ??
        jsonLd['author'] ??
        'Unknown Author');

    final synopsis = _cleanSynopsis(_pickMetaOrText(doc, [
          '.description .hidden-content', // Royal Road
          '.wi_fic_desc', // ScribbleHub
          '.inner', // FreeWebNovel synopsis
          '.m-desc .txt',
          '.summary__content', // Madara
          '.entry-content[itemprop="description"]', // LightNovelWP
          '.p-novel__summary', // Syosetu modern
          '#novel_ex', // Syosetu legacy
          '.summary blockquote', // AO3
          '.desc-text', // NovelFull
          '.section-body.summary .content', // NovelBuddy
          '.inform-intr-txt', // Chireads
          '.summary .content',
          '.description',
        ], metaKeys: ['og:description', 'description', 'twitter:description']) ??
        jsonLd['description'] ??
        'Scraped from $sourceName — read online or download chapters for offline access.');

    final rawCover = _pickAttr(doc, [
          'meta[property="og:image"]',
          'meta[name="twitter:image"]',
          '.cover-art-container img',
          '.book img',
          '.summary_image img',
          '.m-imgtxt img',
          '.fic_image img',
          '.thumb img',
          '.img-box img',
          '.inform-product img',
        ], ['content', 'data-src', 'src']) ??
        jsonLd['image'];
    final coverUrl = (rawCover != null && rawCover.isNotEmpty)
        ? uri.resolve(rawCover).toString()
        : null;

    // Extract genre chips
    final genres = doc
        .querySelectorAll('.tags a, .genres-content a, .m-tags a, .info a[href*="genre"], .categories a, .genxed a')
        .map((e) => e.text.trim())
        .where((t) => t.isNotEmpty && t.length <= 28)
        .toSet()
        .take(5)
        .toList();

    // Extract chapter list with family-specific selectors first, then smart heuristic fallback
    final links = _extractChapterLinks(doc, uri, family);
    final chapters = <Chapter>[];

    if (links.isNotEmpty) {
      for (final link in links) {
        chapters.add(
          Chapter(
            id: _uuid.v4(),
            index: chapters.length,
            title: link.title,
            content: '',
            sourceUrl: link.url,
            isDownloaded: false, // Online-ready! Streamed immediately when opened, or batch-downloaded
          ),
        );
      }
    } else {
      // Single-chapter page / article fallback
      final text = extractChapterText(doc, uri: uri, source: source);
      if (text.isNotEmpty) {
        chapters.add(
          Chapter(
            id: _uuid.v4(),
            index: 0,
            title: title,
            content: text,
            sourceUrl: uri.toString(),
            isDownloaded: true,
          ),
        );
      }
    }

    if (chapters.isEmpty) {
      chapters.add(
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Chapter 1',
          content: '',
          sourceUrl: uri.toString(),
          isDownloaded: false,
        ),
      );
    }

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: author,
      synopsis: synopsis,
      coverUrl: (coverUrl != null && coverUrl.startsWith('http')) ? coverUrl : null,
      coverColorHex: _colorForFamily(family),
      sourceName: sourceName,
      sourceUrl: uri.toString(),
      language: language,
      isRtl: language == 'ar',
      format: BookFormat.webNovel,
      status: ReadingStatus.reading,
      genres: genres.isEmpty ? [source?.languageLabel ?? 'Web Novel'] : genres,
      chapters: chapters,
      tocComplete: links.isNotEmpty,
    );
  }

  /// Streams/scrapes a single chapter's prose cleanly for online reading OR offline caching.
  Future<String> fetchChapterContent(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme) {
      throw const ScraperException(ScraperErrorKind.invalidUrl, 'Invalid chapter URL.');
    }
    final source = findSourceForUrl(rawUrl);
    final normalized = _normalizeNovelUri(uri, source);
    final res = await _get(
      normalized,
      extraHeaders: {'Referer': '${normalized.scheme}://${normalized.host}/'},
    );

    final contentType = (res.headers['content-type'] ?? '').toLowerCase();
    final body = _decodeHtml(res);
    if (contentType.contains('text/plain') && !body.contains('<html')) {
      return _normalizePlainText(body);
    }

    final doc = html_parser.parse(body);
    final extracted = extractChapterText(doc, uri: normalized, source: source);
    if (extracted.trim().isEmpty) {
      throw ScraperException(
        ScraperErrorKind.emptyContent,
        'No readable chapter text found on ${normalized.host}. The page may load content with JavaScript or require login.',
      );
    }
    return extracted;
  }

  /// Searches a supported community source live and returns matching novel entries.
  Future<List<ScrapedSearchResult>> searchSource(CommunitySource source, String query) async {
    final searchUrl = source.buildSearchUrl(query);
    if (searchUrl == null) return const [];
    final uri = Uri.parse(searchUrl);
    final res = await _get(uri);
    final body = _decodeHtml(res);
    final doc = html_parser.parse(body);
    return parseSearchResults(doc, uri, source);
  }

  /// Pure HTML search results parser (also unit-testable offline).
  List<ScrapedSearchResult> parseSearchResults(
    dom.Document doc,
    Uri baseUri,
    CommunitySource source,
  ) {
    final selectors = <String>[
      '.list-novel .row', // NovelFull family
      '.li-row', // FreeWebNovel / LibRead
      '.novel-item', // FanMTL / WuxiaSpot
      '.fiction-list-item', // Royal Road
      '.search_main_box', // ScribbleHub
      '.c-tabs-item__content', // Madara
      '.listupd .bsx', // LightNovelWP
      '.searchkekka_box', // Syosetu search
      '.book-item', // NovelBuddy
      'ol.work.index.group > li', // AO3
      '.list-group .list-group-item', // Gutenberg
      'li.booklink', // Gutenberg classic search
      'article',
    ];

    final results = <ScrapedSearchResult>[];
    final seen = <String>{};

    for (final sel in selectors) {
      final nodes = doc.querySelectorAll(sel);
      if (nodes.isEmpty) continue;
      for (final node in nodes) {
        final anchor = node.querySelector(
          'h3 a, h2 a, h4 a, .novel-title a, .tit a, .title a, .search_title a, .tt a, .tl a, a.link, a[href*="/novel/"], a[href*="/fiction/"], a[href*="/series/"], a[href*="/ebooks/"], a[href*="/works/"], a[href]',
        );
        final href = anchor?.attributes['href']?.trim();
        if (href == null || href.isEmpty || href.startsWith('#') || href.startsWith('javascript:')) {
          continue;
        }
        final resolved = baseUri.resolve(href).toString();
        if (!seen.add(resolved)) continue;

        final rawTitle = anchor?.text.trim() ?? '';
        final title = node.querySelector('.title, .novel-title, .tit, .tt, .search_title, h3, h2')?.text.trim();
        final finalTitle = (title != null && title.isNotEmpty) ? title : rawTitle;
        if (finalTitle.length < 2) continue;

        final author = node
            .querySelector('.author, .subtitle, .auth, .info-author, a[rel="author"]')
            ?.text
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();

        final rawImg = node.querySelector('img')?.attributes['data-src'] ??
            node.querySelector('img')?.attributes['src'];
        final coverUrl = (rawImg != null && rawImg.isNotEmpty && !rawImg.startsWith('data:'))
            ? baseUri.resolve(rawImg).toString()
            : null;

        results.add(ScrapedSearchResult(
          title: finalTitle.replaceAll(RegExp(r'\s+'), ' '),
          url: resolved,
          sourceName: source.name,
          author: (author != null && author.isNotEmpty) ? author : null,
          coverUrl: coverUrl,
        ));
        if (results.length >= 25) return results;
      }
      if (results.isNotEmpty) return results;
    }

    return results;
  }

  /// Extracts clean readable chapter text from an HTML document, supporting `<p>`, `<br><br>`, and `<div>` layouts.
  String extractChapterText(dom.Document doc, {Uri? uri, CommunitySource? source}) {
    // Special case: WTR-Lab Next.js chapter payload
    if (source?.family == ScraperFamily.wtrLab) {
      final wtrText = _extractWtrLabChapterFromNextData(doc);
      if (wtrText != null && wtrText.trim().length > 40) return wtrText;
    }

    // Clone/clean noisy elements before extraction
    for (final el in doc.querySelectorAll(
      'script, style, noscript, iframe, svg, nav, header, footer, aside, form, .ads, .ad, .adsbygoogle, .chapter-nav, .nav-next, .nav-previous, .author-note-portlet, .sharedaddy, .jp-relatedposts, .comments, #comments, .notice, .hidden',
    )) {
      el.remove();
    }

    const contentSelectors = [
      '.chapter-inner.chapter-content', // Royal Road
      '.chapter-inner',
      '#chp_raw', // ScribbleHub
      '#chapter-content', // NovelFull / AllNovel / LightNovelPub
      '#chr-content', // NovelBin / ReadNovelFull
      '.chapter-content', // FanMTL / WuxiaSpot / NovelFire
      '#article', // FreeWebNovel / LibRead
      '.txt', // FreeWebNovel alternate
      '.reading-content .text-left', // Madara
      '.reading-content',
      '.epcontent', // LightNovelWP (KolNovel / SakuraNovel / IndoWebNovel)
      '.p-novel__body .p-novel__text', // Syosetu modern
      '.p-novel__body',
      '#novel_honbun', // Syosetu legacy
      '.chapter__content', // NovelBuddy
      '#showReading', // NovelHi
      '.userstuff', // AO3
      '#content', // Chireads
      '.chapter-text', // Ranobe RU
      '.entry-content',
      'article .content',
      'article',
      'main',
    ];

    dom.Element? container;
    for (final sel in contentSelectors) {
      final el = doc.querySelector(sel);
      if (el != null && el.text.trim().length >= 80) {
        container = el;
        break;
      }
    }

    container ??= _findLargestProseContainer(doc);
    if (container == null) return '';

    final paragraphs = _extractParagraphsFromElement(container);
    final cleaned = paragraphs
        .map(_stripBoilerplate)
        .where((p) => p.length > 1)
        .toList();

    return cleaned.join('\n\n');
  }

  List<String> _extractParagraphsFromElement(dom.Element container) {
    final pEls = container.querySelectorAll('p');
    if (pEls.length >= 2) {
      final paras = pEls
          .map((e) => _normalizeWhitespace(e.text))
          .where((t) => t.isNotEmpty)
          .toList();
      final totalChars = paras.fold(0, (s, p) => s + p.length);
      if (totalChars >= 120) return paras;
    }

    // Handle <br>-separated prose (common on Syosetu, FanMTL, MTL sites)
    var html = container.innerHtml;
    html = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    html = html.replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), '\n\n');
    final stripped = html_parser.parseFragment(html).text ?? '';
    return stripped
        .split(RegExp(r'\n+'))
        .map(_normalizeWhitespace)
        .where((t) => t.length > 1)
        .toList();
  }

  dom.Element? _findLargestProseContainer(dom.Document doc) {
    dom.Element? best;
    int bestScore = 0;
    for (final el in doc.querySelectorAll('div, section, article')) {
      final textLen = el.text.trim().length;
      if (textLen < 180) continue;
      final pCount = el.querySelectorAll('p').length;
      final linkLen = el.querySelectorAll('a').fold(0, (s, a) => s + a.text.length);
      // Avoid navigation / link-heavy wrappers
      if (linkLen > textLen * 0.4) continue;
      final score = (pCount * 100) + textLen - (linkLen * 2);
      if (score > bestScore && textLen < 200000) {
        bestScore = score;
        best = el;
      }
    }
    return best ?? doc.body;
  }

  List<({String title, String url})> _extractChapterLinks(
    dom.Document doc,
    Uri uri,
    ScraperFamily family,
  ) {
    final selectorGroups = <List<String>>[
      // Family-specific exact TOC selectors
      if (family == ScraperFamily.royalRoad) ['#chapters tbody tr a'],
      if (family == ScraperFamily.scribbleHub) ['.toc_ol a', 'li.toc_w a'],
      if (family == ScraperFamily.novelFull) ['#list-chapter .list-chapter li a', '.list-chapter li a', '#chapter-list li a'],
      if (family == ScraperFamily.freeWebNovel) ['#idData li a', 'ul.ul-list5 li a'],
      if (family == ScraperFamily.lightNovelWp) ['.eplister ul li a', '.eplisterfull ul li a'],
      if (family == ScraperFamily.madaraWp) ['.wp-manga-chapter a', '.listing-chapters_wrap a'],
      if (family == ScraperFamily.syosetu) ['.p-eplist__subtitle a', '.index_box .subtitle a'],
      if (family == ScraperFamily.fanMtl) ['.chapter-list li a', 'ul.chapter-list a'],
      if (family == ScraperFamily.novelBuddy) ['#chapter-list li a', '.chapter-list a'],
      if (family == ScraperFamily.ao3) ['ol.chapter.index a'],
      if (family == ScraperFamily.chireads) ['.chapitre-table a', '.chapitre a'],
      if (family == ScraperFamily.ranobeRu) ['.chapter-list a', '.chapters-list a'],
      // Universal fallbacks
      [
        '#chapters tbody tr a',
        '.eplister ul li a',
        '.wp-manga-chapter a',
        '.p-eplist__subtitle a',
        '.toc_ol a',
        '#idData li a',
        'ul.ul-list5 li a',
        '#list-chapter .list-chapter li a',
        '.chapter-list li a',
        '#chapter-list li a',
        'ol.chapter.index a',
        '.chapitre-table a',
      ],
      ['a[href*="chapter"]', 'a[href*="chapitre"]', 'a[href*="chap-"]', 'a[href*="/ch-"]'],
    ];

    final out = <({String title, String url})>[];
    final seen = <String>{};

    for (final group in selectorGroups) {
      out.clear();
      seen.clear();
      for (final sel in group) {
        for (final a in doc.querySelectorAll(sel)) {
          final href = a.attributes['href']?.trim() ??
              a.parent?.attributes['data-url']?.trim();
          if (href == null || href.isEmpty || href.startsWith('#') || href.startsWith('javascript:')) {
            continue;
          }
          final resolved = uri.resolve(href).toString();
          if (resolved == uri.toString() || !seen.add(resolved)) continue;
          final rawText = a.querySelector('.chapternum, .chapter-title, .epl-title')?.text ?? a.text;
          final label = _normalizeWhitespace(rawText);
          if (label.isEmpty || label.length > 160) continue;
          out.add((title: label, url: resolved));
          if (out.length >= 2500) break;
        }
      }
      if (out.isNotEmpty) {
        // LightNovelWP & Madara often list newest-first; reverse if chapter 1 appears at the end
        if (_looksReversed(out)) {
          return out.reversed.toList();
        }
        return out;
      }
    }

    return out;
  }

  bool _looksReversed(List<({String title, String url})> list) {
    if (list.length < 3) return false;
    final firstNum = _extractFirstNumber(list.first.title);
    final lastNum = _extractFirstNumber(list.last.title);
    if (firstNum != null && lastNum != null && firstNum > lastNum && lastNum <= 2) {
      return true;
    }
    return false;
  }

  int? _extractFirstNumber(String s) {
    final m = RegExp(r'(?:ch(?:apter)?\.?|ep\.?|#|\s)?(\d{1,5})\b', caseSensitive: false).firstMatch(s);
    return m != null ? int.tryParse(m.group(1)!) : null;
  }

  // ---- Family-Specific AJAX / Multi-page Fetchers ----

  Future<List<({String title, String url})>> _fetchGenericChapters(String ajaxUrl, Uri baseUri) async {
    final res = await _get(Uri.parse(ajaxUrl));
    final frag = html_parser.parse(_decodeHtml(res));
    final list = <({String title, String url})>[];
    final seen = <String>{};
    for (final a in frag.querySelectorAll('a, option')) {
      final href = a.localName == 'option' ? a.attributes['value'] : a.attributes['href'];
      final text = _normalizeWhitespace(a.text);
      if (href == null || href.trim().isEmpty || text.isEmpty) continue;
      final resolved = baseUri.resolve(href.trim()).toString();
      if (seen.add(resolved)) list.add((title: text, url: resolved));
    }
    return list;
  }

  Future<List<Chapter>> _fetchNovelFullAjaxChapters(dom.Document doc, Uri uri) async {
    final id = doc.querySelector('#rating')?.attributes['data-novel-id'] ??
        doc.querySelector('[data-novel-id]')?.attributes['data-novel-id'] ??
        RegExp(r'novelId\s*[:=]\s*(\d+)').firstMatch(doc.outerHtml)?.group(1);
    if (id == null || id.isEmpty) return const [];

    final base = '${uri.scheme}://${uri.host}';
    for (final path in [
      '$base/ajax/chapter-archive?novelId=$id',
      '$base/ajax-chapter-option?novelId=$id',
      '$base/ajax/chapter-option?novelId=$id',
    ]) {
      try {
        final raw = await _fetchGenericChapters(path, uri);
        if (raw.isNotEmpty) {
          return List.generate(
            raw.length,
            (i) => Chapter(
              id: _uuid.v4(),
              index: i,
              title: raw[i].title,
              content: '',
              sourceUrl: raw[i].url,
              isDownloaded: false,
            ),
          );
        }
      } catch (_) {}
    }
    return const [];
  }

  Future<List<Chapter>> _fetchFreeWebNovelAjaxChapters(dom.Document doc, Uri uri) async {
    final id = doc.querySelector('#idData')?.attributes['data-id'] ??
        doc.querySelector('meta[property="og:novel:novel_id"]')?.attributes['content'] ??
        RegExp(r'aid\s*=\s*["\x27]?(\d+)').firstMatch(doc.outerHtml)?.group(1);
    if (id == null || id.isEmpty) return const [];
    final base = '${uri.scheme}://${uri.host}';
    final res = await _post(
      Uri.parse('$base/api/chapterlist.php'),
      body: {'aid': id},
    );
    final frag = html_parser.parse(_decodeHtml(res));
    final list = <Chapter>[];
    final seen = <String>{};
    for (final a in frag.querySelectorAll('a, option')) {
      final href = a.localName == 'option' ? a.attributes['value'] : a.attributes['href'];
      final text = _normalizeWhitespace(a.text);
      if (href == null || href.trim().isEmpty || text.isEmpty) continue;
      final resolved = uri.resolve(href.trim()).toString();
      if (seen.add(resolved)) {
        list.add(Chapter(
          id: _uuid.v4(),
          index: list.length,
          title: text,
          content: '',
          sourceUrl: resolved,
          isDownloaded: false,
        ));
      }
    }
    return list;
  }

  Future<List<Chapter>> _fetchScribbleHubAllChapters(dom.Document doc, Uri uri) async {
    final postId = doc.querySelector('#mypostid')?.attributes['value'];
    if (postId == null || postId.isEmpty) return const [];
    final base = '${uri.scheme}://${uri.host}';
    final res = await _post(
      Uri.parse('$base/wp-admin/admin-ajax.php'),
      body: {
        'action': 'wi_getreleases_pagination',
        'pagenum': '-1',
        'mypostid': postId,
      },
    );
    final frag = html_parser.parse(_decodeHtml(res));
    final items = <({String title, String url})>[];
    final seen = <String>{};
    for (final a in frag.querySelectorAll('a.toc_a, li a')) {
      final href = a.attributes['href']?.trim();
      final text = _normalizeWhitespace(a.text);
      if (href == null || href.isEmpty || text.isEmpty) continue;
      final resolved = uri.resolve(href).toString();
      if (seen.add(resolved)) items.add((title: text, url: resolved));
    }
    final ordered = _looksReversed(items) ? items.reversed.toList() : items;
    return List.generate(
      ordered.length,
      (i) => Chapter(
        id: _uuid.v4(),
        index: i,
        title: ordered[i].title,
        content: '',
        sourceUrl: ordered[i].url,
        isDownloaded: false,
      ),
    );
  }

  Future<List<Chapter>> _fetchMadaraAjaxChapters(Uri uri) async {
    final cleanPath = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
    final ajaxUri = uri.replace(path: '${cleanPath}ajax/chapters/');
    final res = await _post(ajaxUri, body: const {});
    final frag = html_parser.parse(_decodeHtml(res));
    final items = <({String title, String url})>[];
    final seen = <String>{};
    for (final a in frag.querySelectorAll('.wp-manga-chapter a, li a')) {
      final href = a.attributes['href']?.trim();
      final text = _normalizeWhitespace(a.text);
      if (href == null || href.isEmpty || text.isEmpty) continue;
      final resolved = uri.resolve(href).toString();
      if (seen.add(resolved)) items.add((title: text, url: resolved));
    }
    final ordered = _looksReversed(items) ? items.reversed.toList() : items;
    return List.generate(
      ordered.length,
      (i) => Chapter(
        id: _uuid.v4(),
        index: i,
        title: ordered[i].title,
        content: '',
        sourceUrl: ordered[i].url,
        isDownloaded: false,
      ),
    );
  }

  Future<List<Chapter>> _fetchSyosetuPaginatedChapters(
    dom.Document firstDoc,
    Uri uri, {
    int maxPages = 8,
  }) async {
    final seen = <String>{};
    final items = <({String title, String url})>[];

    void collect(dom.Document d) {
      for (final a in d.querySelectorAll('.p-eplist__subtitle a, .index_box .subtitle a')) {
        final href = a.attributes['href']?.trim();
        final text = _normalizeWhitespace(a.text);
        if (href == null || href.isEmpty || text.isEmpty) continue;
        final resolved = uri.resolve(href).toString();
        if (seen.add(resolved)) items.add((title: text, url: resolved));
      }
    }

    collect(firstDoc);

    // Find max page from ?p=N pagination links
    int maxPageFound = 1;
    for (final a in firstDoc.querySelectorAll('a[href*="?p="]')) {
      final m = RegExp(r'\?p=(\d+)').firstMatch(a.attributes['href'] ?? '');
      if (m != null) {
        final p = int.tryParse(m.group(1)!) ?? 1;
        if (p > maxPageFound) maxPageFound = p;
      }
    }
    final targetPages = maxPageFound.clamp(1, maxPages);
    for (int page = 2; page <= targetPages; page++) {
      final nextUri = uri.replace(queryParameters: {'p': '$page'});
      final res = await _get(nextUri);
      collect(html_parser.parse(_decodeHtml(res)));
    }

    return List.generate(
      items.length,
      (i) => Chapter(
        id: _uuid.v4(),
        index: i,
        title: items[i].title,
        content: '',
        sourceUrl: items[i].url,
        isDownloaded: false,
      ),
    );
  }

  Novel? _parseWtrLabNextData(dom.Document doc, Uri uri, String sourceName, String language) {
    final script = doc.querySelector('#__NEXT_DATA__');
    if (script == null) return null;
    try {
      final data = jsonDecode(script.text) as Map<String, dynamic>;
      final pageProps = (data['props'] as Map?)?['pageProps'] as Map?;
      final serie = (pageProps?['serie'] as Map?)?['serie_data'] as Map? ??
          pageProps?['serie'] as Map?;
      if (serie == null) return null;

      final serieData = (serie['data'] as Map?) ?? {};
      final title = (serieData['title'] ?? serie['title'] ?? uri.host).toString();
      final author = (serieData['author'] ?? 'Unknown Author').toString();
      final desc = (serieData['description'] ?? 'WTR-Lab novel ready for online reading.').toString();
      final cover = serieData['image']?.toString();
      final chapterCount = int.tryParse((serie['chapter_count'] ?? '0').toString()) ?? 0;

      final chapters = <Chapter>[];
      final rawId = serie['raw_id'] ?? serie['slug'] ?? '';
      final slug = serie['slug'] ?? '';
      final basePath = uri.path.contains('/serie-') ? uri.path : '/en/serie-$rawId/$slug';
      final limit = chapterCount.clamp(0, 500);
      for (int i = 1; i <= limit; i++) {
        chapters.add(Chapter(
          id: _uuid.v4(),
          index: i - 1,
          title: 'Chapter $i',
          content: '',
          sourceUrl: '${uri.scheme}://${uri.host}$basePath/chapter-$i',
          isDownloaded: false,
        ));
      }

      return Novel(
        id: _uuid.v4(),
        title: title,
        author: author,
        synopsis: desc,
        coverUrl: (cover != null && cover.startsWith('http')) ? cover : null,
        coverColorHex: 0xFF283A4E,
        sourceName: sourceName,
        sourceUrl: uri.toString(),
        language: language,
        genres: const ['MTL', 'Web Novel'],
        chapters: chapters,
      );
    } catch (_) {
      return null;
    }
  }

  String? _extractWtrLabChapterFromNextData(dom.Document doc) {
    final script = doc.querySelector('#__NEXT_DATA__');
    if (script == null) return null;
    try {
      final data = jsonDecode(script.text) as Map<String, dynamic>;
      final pageProps = (data['props'] as Map?)?['pageProps'] as Map?;
      final ch = pageProps?['chapter'] as Map?;
      final body = ch?['data'] is Map ? (ch!['data']['body']) : ch?['body'];
      if (body is List) {
        return body.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).join('\n\n');
      }
      if (body is String && body.trim().isNotEmpty) {
        return _normalizePlainText(body);
      }
    } catch (_) {}
    return null;
  }

  Future<Novel?> _scrapeProjectGutenberg(Uri uri) async {
    final match = RegExp(r'/ebooks/(\d+)').firstMatch(uri.path);
    if (match == null) return null;
    final id = match.group(1)!;
    final metaRes = await _get(uri);
    final metaDoc = html_parser.parse(_decodeHtml(metaRes));
    final title = _cleanTitle(_pickMetaOrText(metaDoc, ['h1'], metaKeys: ['og:title']) ?? 'Gutenberg #$id');
    final author = _cleanAuthor(_pickMetaOrText(metaDoc, ['a[itemprop="creator"]', 'td[itemprop="author"] a']) ?? 'Public Domain');
    final cover = _pickAttr(metaDoc, ['meta[property="og:image"]', 'img.cover-art'], ['content', 'src']);

    // Fetch clean UTF-8 plain text book directly from Gutenberg
    final txtUrl = Uri.parse('https://www.gutenberg.org/ebooks/$id.txt.utf-8');
    final txtRes = await _get(txtUrl, timeout: const Duration(seconds: 25));
    final rawText = _decodeHtml(txtRes);
    final chapters = _splitGutenbergTextIntoChapters(rawText);

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: author,
      synopsis: 'Public-domain ebook fetched from Project Gutenberg (${chapters.length} chapters saved offline).',
      coverUrl: (cover != null && cover.isNotEmpty) ? uri.resolve(cover).toString() : null,
      coverColorHex: 0xFF493E2F,
      sourceName: 'Project Gutenberg',
      sourceUrl: uri.toString(),
      language: 'en',
      isClassic: true,
      format: BookFormat.webNovel,
      genres: const ['Classic', 'Public Domain'],
      chapters: chapters,
    );
  }

  List<Chapter> _splitGutenbergTextIntoChapters(String raw) {
    var body = raw.replaceAll('\r\n', '\n');
    final startIdx = body.indexOf('*** START OF');
    if (startIdx >= 0) {
      final nl = body.indexOf('\n', startIdx);
      if (nl >= 0) body = body.substring(nl + 1);
    }
    final endIdx = body.indexOf('*** END OF');
    if (endIdx >= 0) body = body.substring(0, endIdx);
    body = body.trim();

    final splitter = RegExp(r'^(?:CHAPTER|Chapter|BOOK|Book|PART|Part)\s+[IVXLCDM\d]+[^\n]*$', multiLine: true);
    final matches = splitter.allMatches(body).toList();
    final chapters = <Chapter>[];

    if (matches.length >= 2) {
      for (int i = 0; i < matches.length && i < 200; i++) {
        final end = i + 1 < matches.length ? matches[i + 1].start : body.length;
        final heading = matches[i].group(0)?.trim() ?? 'Chapter ${i + 1}';
        final content = body.substring(matches[i].end, end).trim();
        if (content.length < 40) continue;
        chapters.add(Chapter(
          id: _uuid.v4(),
          index: chapters.length,
          title: heading,
          content: _normalizePlainText(content),
          isDownloaded: true,
        ));
      }
    }

    if (chapters.isEmpty) {
      // Chunk into readable ~8k-char sections
      const chunkSize = 8000;
      for (int offset = 0; offset < body.length && chapters.length < 150; offset += chunkSize) {
        final end = (offset + chunkSize).clamp(0, body.length);
        chapters.add(Chapter(
          id: _uuid.v4(),
          index: chapters.length,
          title: 'Part ${chapters.length + 1}',
          content: body.substring(offset, end).trim(),
          isDownloaded: true,
        ));
      }
    }
    return chapters;
  }

  // ---- Metadata & Cleanup Helpers ----

  Map<String, String> _extractJsonLd(dom.Document doc) {
    final result = <String, String>{};
    for (final script in doc.querySelectorAll('script[type="application/ld+json"]')) {
      try {
        final decoded = jsonDecode(script.text);
        if (decoded is Map<String, dynamic>) {
          if (decoded['name'] is String) result['name'] ??= decoded['name'] as String;
          if (decoded['headline'] is String) result['name'] ??= decoded['headline'] as String;
          if (decoded['description'] is String) result['description'] ??= decoded['description'] as String;
          if (decoded['image'] is String) result['image'] ??= decoded['image'] as String;
          final author = decoded['author'];
          if (author is Map && author['name'] is String) {
            result['author'] ??= author['name'] as String;
          } else if (author is String) {
            result['author'] ??= author;
          }
        }
      } catch (_) {}
    }
    return result;
  }

  String? _pickMetaOrText(dom.Document doc, List<String> textSelectors, {List<String> metaKeys = const []}) {
    // 1. Check DOM text selectors first
    for (final sel in textSelectors) {
      final el = doc.querySelector(sel);
      final text = _normalizeWhitespace(el?.text ?? '');
      if (text.isNotEmpty) return text;
    }
    // 2. Check <meta content="..."> attributes properly
    for (final key in metaKeys) {
      final meta = doc.querySelector('meta[property="$key"], meta[name="$key"]');
      final content = _normalizeWhitespace(meta?.attributes['content'] ?? '');
      if (content.isNotEmpty) return content;
    }
    return null;
  }

  String? _pickAttr(dom.Document doc, List<String> selectors, List<String> attrs) {
    for (final sel in selectors) {
      final el = doc.querySelector(sel);
      if (el == null) continue;
      for (final a in attrs) {
        final val = el.attributes[a]?.trim();
        if (val != null && val.isNotEmpty && !val.startsWith('data:')) {
          return val;
        }
      }
    }
    return null;
  }

  Novel _buildFromPlainText(Uri uri, String sourceName, String body, String language) {
    final name = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last.replaceAll('.txt', '')
        : sourceName;
    final chapters = _splitGutenbergTextIntoChapters(body);
    return Novel(
      id: _uuid.v4(),
      title: name.isEmpty ? 'Imported Text' : name,
      author: sourceName,
      synopsis: 'Plain-text novel imported from $uri.',
      sourceName: sourceName,
      sourceUrl: uri.toString(),
      language: language,
      format: BookFormat.webNovel,
      chapters: chapters,
    );
  }

  String _cleanTitle(String raw) => _normalizeWhitespace(raw)
      .replaceAll(RegExp(r'\s*[|\-–—]\s*(Royal Road|Scribble Hub|Project Gutenberg|NovelFull|FreeWebNovel|ReadNovelFull|NovelFire|WTR-Lab).*$', caseSensitive: false), '')
      .trim();

  String _cleanAuthor(String raw) => _normalizeWhitespace(raw)
      .replaceFirst(RegExp(r'^(?:by|author|作者)[：:\s]+', caseSensitive: false), '')
      .trim();

  String _cleanSynopsis(String raw) => raw
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  String _normalizeWhitespace(String raw) =>
      raw.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  String _normalizePlainText(String raw) => raw
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  String _stripBoilerplate(String line) {
    final lower = line.toLowerCase();
    if (lower.startsWith('read latest chapters at ') ||
        lower.startsWith('follow current novels on ') ||
        lower.startsWith('source:') && line.length < 70 ||
        lower.contains('novelfull.com') && line.length < 80) {
      return '';
    }
    return line;
  }

  int _colorForFamily(ScraperFamily family) {
    switch (family) {
      case ScraperFamily.royalRoad:
        return 0xFF1F3047;
      case ScraperFamily.scribbleHub:
        return 0xFF283A52;
      case ScraperFamily.syosetu:
        return 0xFF3E4C5E;
      case ScraperFamily.lightNovelWp:
      case ScraperFamily.madaraWp:
        return 0xFF3C2D42;
      case ScraperFamily.projectGutenberg:
        return 0xFF4B3D2C;
      case ScraperFamily.wtrLab:
        return 0xFF243B42;
      default:
        return 0xFF2A3648;
    }
  }
}
