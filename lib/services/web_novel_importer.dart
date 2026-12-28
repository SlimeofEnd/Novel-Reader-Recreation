import 'package:html/dom.dart' as dom;
import 'package:http/http.dart' as http;
import '../data/community_sources.dart';
import '../models/novel.dart';
import 'novel_scraper_engine.dart';

export '../data/community_sources.dart'
    show CommunitySource, ScrapedSearchResult, ScraperFamily, kAllSources, kCommunitySources, findSourceForUrl;
export 'novel_scraper_engine.dart' show ScraperErrorKind, ScraperException;

class WebNovelImporter {
  WebNovelImporter({http.Client? client, String corsProxyUrl = ''})
      : engine = NovelScraperEngine(client: client, corsProxyUrl: corsProxyUrl);

  final NovelScraperEngine engine;

  String get corsProxyUrl => engine.corsProxyUrl;
  set corsProxyUrl(String value) => engine.corsProxyUrl = value;

  String detectSourceName(String url) {
    final s = findSourceForUrl(url);
    if (s != null) return s.name;
    final uri = Uri.tryParse(url);
    return uri?.host.replaceFirst('www.', '') ?? 'Web Link';
  }

  CommunitySource? detectSource(String url) => findSourceForUrl(url);

  Future<Novel> importFromUrl(String rawUrl, {int maxTocPages = 8}) =>
      engine.scrapeNovel(rawUrl, maxTocPages: maxTocPages);

  Novel parseDocument(dom.Document doc, Uri uri, String sourceName) {
    final source = findSourceForUrl(uri.toString());
    return engine.parseNovelDocument(doc, uri, source);
  }

  Future<String> fetchChapterContent(String url) => engine.fetchChapterContent(url);

  Future<List<ScrapedSearchResult>> searchSource(CommunitySource source, String query) =>
      engine.searchSource(source, query);
}
