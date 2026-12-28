import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:arc_reader/data/community_sources.dart';
import 'package:arc_reader/services/novel_scraper_engine.dart';

void main() {
  final engine = NovelScraperEngine();

  group('Community Sources Directory', () {
    test('Includes all 42 community sources across 7 languages', () {
      expect(kCommunitySources.length, 42);
      final langs = kCommunitySources.map((s) => s.language).toSet();
      expect(langs, containsAll(['ar', 'en', 'fr', 'id', 'ja', 'ru', 'multi']));
    });

    test('Prefers most specific host match (free.kolnovel.com over kolnovel.com)', () {
      final freeKol = findSourceForUrl('https://free.kolnovel.com/series/test/');
      final mainKol = findSourceForUrl('https://kolnovel.com/series/test/');
      expect(freeKol?.host, 'free.kolnovel.com');
      expect(mainKol?.host, 'kolnovel.com');
    });
  });

  group('NovelScraperEngine Family Parsers', () {
    test('Reads meta property content attributes properly (fixes old empty bug)', () {
      const html = '''
<html><head>
  <meta property="og:title" content="Horizon Blade"/>
  <meta property="og:description" content="A brisk tale above the cloud line."/>
  <meta property="og:image" content="/covers/horizon.jpg"/>
  <meta name="author" content="R. Vance"/>
</head><body>
  <div class="chapter-list">
    <a href="/book/ch-1">Chapter 1: Ignition</a>
    <a href="/book/ch-2">Chapter 2: Drift</a>
  </div>
</body></html>''';
      final uri = Uri.parse('https://example.com/book/horizon');
      final novel = engine.parseNovelDocument(html_parser.parse(html), uri, null);

      expect(novel.title, 'Horizon Blade');
      expect(novel.author, 'R. Vance');
      expect(novel.synopsis, 'A brisk tale above the cloud line.');
      expect(novel.coverUrl, 'https://example.com/covers/horizon.jpg');
      expect(novel.chapters.length, 2);
      expect(novel.chapters.first.isDownloaded, isFalse);
      expect(novel.chapters.first.sourceUrl, 'https://example.com/book/ch-1');
    });

    test('Parses modern Syosetu .p-eplist TOC and .p-novel__body prose', () {
      const tocHtml = '''
<html><body>
  <h1 class="p-novel__title">霧の港</h1>
  <div class="p-novel__author">作者：<a href="https://mypage.syosetu.com/1/">蒼井湊</a></div>
  <div class="p-novel__summary">静かな港町の冒険。</div>
  <div class="p-eplist">
    <div class="p-eplist__subtitle"><a href="/n9999aa/1/">第1話 出航</a></div>
    <div class="p-eplist__subtitle"><a href="/n9999aa/2/">第2話 灯台</a></div>
  </div>
</body></html>''';
      final source = findSourceForUrl('https://ncode.syosetu.com/n9999aa/')!;
      final novel = engine.parseNovelDocument(
        html_parser.parse(tocHtml),
        Uri.parse('https://ncode.syosetu.com/n9999aa/'),
        source,
      );
      expect(novel.title, '霧の港');
      expect(novel.author, '蒼井湊');
      expect(novel.language, 'ja');
      expect(novel.chapters.length, 2);
      expect(novel.chapters.first.sourceUrl, 'https://ncode.syosetu.com/n9999aa/1/');

      const chHtml = '''
<html><body>
  <div class="p-novel__body">
    <div class="p-novel__text">
      <p>夜の波止場に古いランタンが揺れていた。</p>
      <p>潮の香りが外套に染み込んでいく。</p>
    </div>
  </div>
</body></html>''';
      final prose = engine.extractChapterText(html_parser.parse(chHtml), source: source);
      expect(prose, contains('夜の波止場'));
      expect(prose, contains('潮の香り'));
    });

    test('Reverses newest-first LightNovelWP chapter lists automatically', () {
      const html = '''
<html><body>
  <h1 class="entry-title">Desert Lantern</h1>
  <div class="eplister"><ul>
    <li><a href="/series/desert/ch-3"><span class="chapternum">Chapter 3</span></a></li>
    <li><a href="/series/desert/ch-2"><span class="chapternum">Chapter 2</span></a></li>
    <li><a href="/series/desert/ch-1"><span class="chapternum">Chapter 1</span></a></li>
  </ul></div>
</body></html>''';
      final source = findSourceForUrl('https://kolnovel.com/series/desert/')!;
      final novel = engine.parseNovelDocument(
        html_parser.parse(html),
        Uri.parse('https://kolnovel.com/series/desert/'),
        source,
      );
      expect(novel.isRtl, isTrue);
      expect(novel.chapters.first.title, 'Chapter 1');
      expect(novel.chapters.last.title, 'Chapter 3');
    });

    test('Parses FreeWebNovel #idData TOC and <br>-separated prose', () {
      const tocHtml = '''
<html><body>
  <h1 class="tit">Skyward Forge</h1>
  <ul id="idData" class="ul-list5">
    <li><a href="/novel/skyward/chapter-1">Chapter 1 - Spark</a></li>
    <li><a href="/novel/skyward/chapter-2">Chapter 2 - Anvil</a></li>
  </ul>
</body></html>''';
      final source = findSourceForUrl('https://freewebnovel.com/novel/skyward')!;
      final novel = engine.parseNovelDocument(
        html_parser.parse(tocHtml),
        Uri.parse('https://freewebnovel.com/novel/skyward'),
        source,
      );
      expect(novel.title, 'Skyward Forge');
      expect(novel.chapters.length, 2);

      const chHtml = '''
<html><body>
  <div id="article">
    First sentence of a bright morning in the mountain workshop.<br/><br/>
    Second sentence echoing across the hammer-struck courtyard with steady rhythm.
  </div>
</body></html>''';
      final text = engine.extractChapterText(html_parser.parse(chHtml), source: source);
      expect(text, contains('First sentence'));
      expect(text, contains('Second sentence'));
    });

    test('Parses WTR-Lab Next.js __NEXT_DATA__ payload', () {
      const html = '''
<html><body>
  <script id="__NEXT_DATA__" type="application/json">
  {"props":{"pageProps":{"serie":{"raw_id":"42","slug":"cloud-sect","chapter_count":3,"data":{"title":"Cloud Sect Alchemist","author":"Mo Lin","description":"Quiet alchemy above the mist."}}}}}
  </script>
</body></html>''';
      final source = findSourceForUrl('https://wtr-lab.com/en/serie-42/cloud-sect')!;
      final novel = engine.parseNovelDocument(
        html_parser.parse(html),
        Uri.parse('https://wtr-lab.com/en/serie-42/cloud-sect'),
        source,
      );
      expect(novel.title, 'Cloud Sect Alchemist');
      expect(novel.author, 'Mo Lin');
      expect(novel.chapters.length, 3);
      expect(novel.chapters.first.sourceUrl, 'https://wtr-lab.com/en/serie-42/cloud-sect/chapter-1');
    });

    test('Parses search results across FreeWebNovel/RoyalRoad-style cards', () {
      const searchHtml = '''
<html><body>
  <div class="li-row">
    <h3 class="tit"><a href="/novel/dawn-runner">Dawn Runner</a></h3>
    <span class="author">E. Cross</span>
  </div>
</body></html>''';
      final source = findSourceForUrl('https://freewebnovel.com/')!;
      final hits = engine.parseSearchResults(
        html_parser.parse(searchHtml),
        Uri.parse('https://freewebnovel.com/search/'),
        source,
      );
      expect(hits.length, 1);
      expect(hits.first.title, 'Dawn Runner');
      expect(hits.first.url, 'https://freewebnovel.com/novel/dawn-runner');
      expect(hits.first.author, 'E. Cross');
    });
  });
}
