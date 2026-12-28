import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arc_reader/data/achievements_catalog.dart';
import 'package:arc_reader/main.dart';
import 'package:arc_reader/models/novel.dart';
import 'package:arc_reader/services/file_importer.dart';
import 'package:arc_reader/services/opds_service.dart';
import 'package:arc_reader/services/story_companion_service.dart';
import 'package:arc_reader/services/web_novel_importer.dart';
import 'package:arc_reader/state/app_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Core Services & Clean-Room Logic', () {
    test('FileImporter parses multi-chapter TXT cleanly', () {
      final importer = FileImporter();
      const raw = '''Chapter 1 - Departure
The harbor smelled of cedar and rain as the vessel pulled away.

Chapter 2 - Open Water
Bright constellations rose above the calm indigo horizon.''';
      final novel = importer.importBytes(
        fileName: 'harbor_tale.txt',
        bytes: Uint8List.fromList(utf8.encode(raw)),
      );
      expect(novel.format, BookFormat.txt);
      expect(novel.chapters.length, 2);
      expect(novel.chapters.first.title, 'Chapter 1 - Departure');
      expect(novel.chapters.last.content, contains('constellations'));
    });

    test('FileImporter parses real EPUB archive structure', () {
      final archive = Archive();
      const containerXml = '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>''';
      const opfXml = '''<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>Test Almanac</dc:title>
    <dc:creator>Ada Vale</dc:creator>
    <dc:description>A compact test EPUB.</dc:description>
  </metadata>
  <manifest>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine><itemref idref="ch1"/></spine>
</package>''';
      const ch1Html = '''<html><body><h1>Chapter One</h1><p>This is a full test paragraph inside a packaged EPUB spine document.</p></body></html>''';

      void addStr(String name, String text) {
        final b = utf8.encode(text);
        archive.addFile(ArchiveFile(name, b.length, b));
      }

      addStr('META-INF/container.xml', containerXml);
      addStr('OEBPS/content.opf', opfXml);
      addStr('OEBPS/ch1.xhtml', ch1Html);

      final epubBytes = Uint8List.fromList(ZipEncoder().encode(archive));
      final novel = FileImporter().importBytes(
        fileName: 'almanac.epub',
        bytes: epubBytes,
      );

      expect(novel.title, 'Test Almanac');
      expect(novel.author, 'Ada Vale');
      expect(novel.format, BookFormat.epub);
      expect(novel.chapters.length, 1);
      expect(novel.chapters.first.title, 'Chapter One');
    });

    test('WebNovelImporter extracts metadata and chapter links from HTML', () {
      const sampleHtml = '''
<html>
  <head>
    <meta property="og:title" content="Starlight Courier" />
    <meta property="og:description" content="Across silent orbits." />
    <meta name="author" content="J. Rowan" />
  </head>
  <body>
    <article>
      <p>The courier checked the pressure seal before stepping outside the airlock.</p>
    </article>
    <div class="chapter-list">
      <a href="/fiction/1/chapter-2">Chapter 2 - Dock Six</a>
    </div>
  </body>
</html>''';
      final doc = html_parser.parse(sampleHtml);
      final novel = WebNovelImporter().parseDocument(
        doc,
        Uri.parse('https://www.royalroad.com/fiction/1'),
        'Royal Road',
      );
      expect(novel.title, 'Starlight Courier');
      expect(novel.author, 'J. Rowan');
      expect(novel.chapters.length, 1);
      expect(novel.chapters.first.sourceUrl, 'https://www.royalroad.com/fiction/1/chapter-2');
      expect(novel.chapters.first.isDownloaded, isFalse);
    });

    test('OpdsService parses Atom catalog entries', () {
      const xml = '''<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <title>Northern Tales</title>
    <author><name>K. Holm</name></author>
    <summary>Cold-weather short fiction.</summary>
    <link rel="http://opds-spec.org/acquisition" type="application/epub+zip" href="/books/northern.epub"/>
  </entry>
</feed>''';
      final entries = OpdsService().parseAtomXml(xml, Uri.parse('https://example.org/opds'));
      expect(entries.length, 1);
      expect(entries.first.title, 'Northern Tales');
      expect(entries.first.linkUrl, 'https://example.org/books/northern.epub');
    });

    test('StoryCompanionService strictly hides future spoilers', () {
      final novel = Novel(
        id: 'n1',
        title: 'Secret Harbor',
        author: 'A. B.',
        synopsis: 'Test',
        chapters: [
          Chapter(id: 'c0', index: 0, title: 'Ch 1', content: 'Elena arrived with a lantern.'),
          Chapter(id: 'c1', index: 1, title: 'Ch 2', content: 'The secret traitor was Marcus all along!'),
        ],
        characters: [
          CharacterEntry(id: 'elena', name: 'Elena', role: 'Scout', firstChapterIndex: 0),
          CharacterEntry(id: 'marcus', name: 'Marcus', role: 'Traitor', firstChapterIndex: 1),
        ],
      );

      final companion = StoryCompanionService();
      final recap = companion.buildSpoilerFreeRecap(novel, 0);
      expect(recap.chapterSummaries.length, 1);
      expect(recap.visibleCharacters.length, 1);
      expect(recap.visibleCharacters.first.name, 'Elena');

      final answer = companion.askSpoilerFree(novel, 0, 'Who is Marcus?');
      expect(answer, contains('spoiler-free'));
      expect(answer, isNot(contains('traitor')));
    });

    test('Books-only replace restore does not wipe web novels', () async {
      final c = AppController();
      await c.init();
      final initialWebCount = c.activeWebNovels.length;
      expect(initialWebCount, greaterThan(0));

      final booksBackup = c.exportBackup(scope: 'books');
      await c.restoreBackup(booksBackup, replace: true);

      expect(c.activeWebNovels.length, initialWebCount);
    });

    test('TermReplacement .txt import parses word=replacement rules', () async {
      final c = AppController();
      await c.init();
      final added = await c.importTermsFromTxt('# comment\nDao=Dow\nXian=Shyen\n');
      expect(added, 2);
      expect(c.termReplacements.any((t) => t.source == 'Dao' && t.replacement == 'Dow'), isTrue);
    });

    test('Achievements catalog has 55 badges and 9x9 tiers', () {
      expect(kAchievementsCatalog.length, 55);
      final r = computeReaderRank(450);
      expect(r.overallLevel, greaterThanOrEqualTo(1));
      expect(r.overallLevel, lessThanOrEqualTo(81));
    });
  });

  group('LumenShelf UI Smoke Test', () {
    testWidgets('Renders Library and navigates across primary tabs', (tester) async {
      final c = AppController();
      await c.init();

      await tester.pumpWidget(LumenShelfApp(controller: c));
      await tester.pumpAndSettle();

      expect(find.text('LumenShelf'), findsOneWidget);
      expect(find.text('CONTINUE READING'), findsOneWidget);

      await tester.tap(find.text('Books').last);
      await tester.pumpAndSettle();
      expect(find.text('Public Classics'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_link_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Scrape & Preview'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.headphones_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Narration Controls'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.insights_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Year Card'), findsOneWidget);

      // Go back to Library and open the Reader screen
      await tester.tap(find.byIcon(Icons.auto_stories_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Passage Tools'), findsNothing);
      expect(find.byTooltip('Story Recap'), findsOneWidget);

      c.dispose();
    });
  });
}
