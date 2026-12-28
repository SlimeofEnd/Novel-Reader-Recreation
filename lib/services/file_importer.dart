import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:xml/xml.dart';
import '../models/novel.dart';

class FileImporter {
  final _uuid = const Uuid();

  Novel importBytes({
    required String fileName,
    required Uint8List bytes,
    String? folderName,
    String? seriesName,
  }) {
    final ext = p.extension(fileName).toLowerCase();
    final baseName = p.basenameWithoutExtension(fileName);

    switch (ext) {
      case '.epub':
        return _parseEpub(baseName, bytes, folderName: folderName, seriesName: seriesName);
      case '.cbz':
      case '.zip':
        return _parseCbz(baseName, bytes, folderName: folderName, seriesName: seriesName);
      case '.pdf':
        return _buildPdfStub(baseName, bytes, folderName: folderName, seriesName: seriesName);
      case '.txt':
      case '.md':
      default:
        return _parseTxt(baseName, bytes, folderName: folderName, seriesName: seriesName);
    }
  }

  Novel _parseTxt(
    String title,
    Uint8List bytes, {
    String? folderName,
    String? seriesName,
  }) {
    final text = utf8.decode(bytes, allowMalformed: true).replaceAll('\r\n', '\n').trim();
    final chapterSplitter = RegExp(
      r'^(?:Chapter|CHAPTER|Part|PART|Book|BOOK)\s+[\dIVXLCDM]+[^\n]*$',
      multiLine: true,
    );
    final matches = chapterSplitter.allMatches(text).toList();
    final chapters = <Chapter>[];

    if (matches.length >= 2) {
      for (int i = 0; i < matches.length; i++) {
        final start = matches[i].start;
        final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
        final heading = matches[i].group(0)?.trim() ?? 'Chapter ${i + 1}';
        final body = text.substring(matches[i].end, end).trim();
        chapters.add(Chapter(
          id: _uuid.v4(),
          index: i,
          title: heading,
          content: body.isEmpty ? text.substring(start, end).trim() : body,
          isDownloaded: true,
        ));
      }
    } else {
      // Split large text cleanly into readable chunks if needed
      const chunkTarget = 12000;
      if (text.length <= chunkTarget) {
        chapters.add(Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Chapter 1',
          content: text.isEmpty ? '(Empty file)' : text,
          isDownloaded: true,
        ));
      } else {
        final paras = text.split(RegExp(r'\n\s*\n+'));
        final buf = StringBuffer();
        int idx = 0;
        for (final para in paras) {
          if (buf.length + para.length > chunkTarget && buf.isNotEmpty) {
            chapters.add(Chapter(
              id: _uuid.v4(),
              index: idx,
              title: 'Part ${idx + 1}',
              content: buf.toString().trim(),
              isDownloaded: true,
            ));
            idx++;
            buf.clear();
          }
          buf.writeln(para.trim());
          buf.writeln();
        }
        if (buf.toString().trim().isNotEmpty) {
          chapters.add(Chapter(
            id: _uuid.v4(),
            index: idx,
            title: 'Part ${idx + 1}',
            content: buf.toString().trim(),
            isDownloaded: true,
          ));
        }
      }
    }

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: 'Local File',
      synopsis: 'Imported plain-text book (${chapters.length} chapters).',
      coverColorHex: 0xFF3E5248,
      sourceName: 'Imported TXT',
      format: BookFormat.txt,
      status: ReadingStatus.reading,
      genres: const ['Imported', 'TXT'],
      folderName: folderName,
      seriesName: seriesName,
      chapters: chapters,
    );
  }

  Novel _parseEpub(
    String fallbackTitle,
    Uint8List bytes, {
    String? folderName,
    String? seriesName,
  }) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = <String, ArchiveFile>{};
    for (final f in archive) {
      if (f.isFile) {
        files[f.name.replaceAll('\\', '/')] = f;
      }
    }

    String title = fallbackTitle;
    String author = 'Unknown Author';
    String synopsis = 'Imported EPUB book ready for offline reading and TTS.';
    String? opfPath;

    // 1. Read META-INF/container.xml
    final container = files['META-INF/container.xml'];
    if (container != null) {
      final xml = XmlDocument.parse(utf8.decode(container.content as List<int>, allowMalformed: true));
      final rootfile = xml.findAllElements('rootfile').firstOrNull;
      opfPath = rootfile?.getAttribute('full-path');
    }

    final spineHrefs = <String>[];
    if (opfPath != null && files.containsKey(opfPath)) {
      final opfDir = p.posix.dirname(opfPath);
      final opfXml = XmlDocument.parse(
        utf8.decode(files[opfPath]!.content as List<int>, allowMalformed: true),
      );
      final titleEl = opfXml.findAllElements('dc:title').firstOrNull ??
          opfXml.findAllElements('title').firstOrNull;
      if (titleEl != null && titleEl.innerText.trim().isNotEmpty) {
        title = titleEl.innerText.trim();
      }
      final creatorEl = opfXml.findAllElements('dc:creator').firstOrNull ??
          opfXml.findAllElements('creator').firstOrNull;
      if (creatorEl != null && creatorEl.innerText.trim().isNotEmpty) {
        author = creatorEl.innerText.trim();
      }
      final descEl = opfXml.findAllElements('dc:description').firstOrNull ??
          opfXml.findAllElements('description').firstOrNull;
      if (descEl != null && descEl.innerText.trim().isNotEmpty) {
        synopsis = html_parser.parseFragment(descEl.innerText).text?.trim() ?? synopsis;
      }

      final manifest = <String, String>{};
      for (final item in opfXml.findAllElements('item')) {
        final id = item.getAttribute('id');
        final href = item.getAttribute('href');
        if (id != null && href != null) {
          final normalized = opfDir == '.'
              ? Uri.decodeFull(href)
              : p.posix.normalize(p.posix.join(opfDir, Uri.decodeFull(href)));
          manifest[id] = normalized;
        }
      }
      for (final ref in opfXml.findAllElements('itemref')) {
        final idref = ref.getAttribute('idref');
        final path = idref != null ? manifest[idref] : null;
        if (path != null && files.containsKey(path)) {
          spineHrefs.add(path);
        }
      }
    }

    // Fallback: collect html/xhtml files sorted by name
    if (spineHrefs.isEmpty) {
      spineHrefs.addAll(
        files.keys
            .where((k) {
              final l = k.toLowerCase();
              return l.endsWith('.xhtml') || l.endsWith('.html') || l.endsWith('.htm');
            })
            .toList()
          ..sort(),
      );
    }

    final chapters = <Chapter>[];
    for (final path in spineHrefs) {
      final raw = utf8.decode(files[path]!.content as List<int>, allowMalformed: true);
      final doc = html_parser.parse(raw);
      doc.querySelectorAll('script, style').forEach((e) => e.remove());

      final heading = doc.querySelector('h1, h2, h3, title')?.text.trim();
      final paras = doc
          .querySelectorAll('p')
          .map((e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((t) => t.isNotEmpty)
          .toList();

      final content = paras.isNotEmpty
          ? paras.join('\n\n')
          : (doc.body?.text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim() ?? '');

      if (content.length < 30) continue; // skip blank/cover-only spine docs

      chapters.add(Chapter(
        id: _uuid.v4(),
        index: chapters.length,
        title: (heading != null && heading.isNotEmpty && heading.length < 90)
            ? heading
            : 'Chapter ${chapters.length + 1}',
        content: content,
        isDownloaded: true,
      ));
    }

    if (chapters.isEmpty) {
      throw const FormatException('Could not extract readable chapters from this EPUB.');
    }

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: author,
      synopsis: synopsis,
      coverColorHex: 0xFF3A304A,
      sourceName: 'Imported EPUB',
      format: BookFormat.epub,
      status: ReadingStatus.reading,
      genres: const ['Imported', 'EPUB'],
      folderName: folderName,
      seriesName: seriesName,
      chapters: chapters,
    );
  }

  Novel _parseCbz(
    String title,
    Uint8List bytes, {
    String? folderName,
    String? seriesName,
  }) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final imgFiles = archive
        .where((f) => f.isFile)
        .where((f) {
          final l = f.name.toLowerCase();
          return l.endsWith('.jpg') ||
              l.endsWith('.jpeg') ||
              l.endsWith('.png') ||
              l.endsWith('.webp');
        })
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    if (imgFiles.isEmpty) {
      throw const FormatException('No comic image pages found inside archive.');
    }

    final limited = imgFiles.take(40).toList(); // keep memory friendly
    final encoded = limited
        .map((f) => base64Encode(Uint8List.fromList(f.content as List<int>)))
        .toList();

    return Novel(
      id: _uuid.v4(),
      title: title,
      author: 'Comic Archive',
      synopsis:
          'Imported CBZ comic with ${encoded.length} pages. Supports Manga RTL & Webtoon vertical scroll.',
      coverColorHex: 0xFF3D2E3F,
      sourceName: 'Imported CBZ',
      format: BookFormat.cbz,
      status: ReadingStatus.reading,
      genres: const ['Comic', 'CBZ'],
      isRtl: true,
      folderName: folderName,
      seriesName: seriesName,
      chapters: [
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Issue 1 (${encoded.length} pages)',
          content: 'Comic archive chapter containing ${encoded.length} pages.',
          comicPagesBase64: encoded,
          wordCountOverride: 0,
          isDownloaded: true,
        ),
      ],
    );
  }

  Novel _buildPdfStub(
    String title,
    Uint8List bytes, {
    String? folderName,
    String? seriesName,
  }) {
    final kb = (bytes.length / 1024).round();
    return Novel(
      id: _uuid.v4(),
      title: title,
      author: 'Local PDF',
      synopsis:
          'Imported PDF document ($kb KB). Stored on your shelf with reading progress and notes.',
      coverColorHex: 0xFF54352F,
      sourceName: 'Imported PDF',
      format: BookFormat.pdf,
      status: ReadingStatus.reading,
      genres: const ['Imported', 'PDF'],
      folderName: folderName,
      seriesName: seriesName,
      totalPagesInPdf: (kb / 18).clamp(1, 500).round(),
      chapters: [
        Chapter(
          id: _uuid.v4(),
          index: 0,
          title: 'Document Overview',
          content:
              'PDF "$title" ($kb KB) is safely cataloged on your Books shelf.\n\nTip: For reflowable themes, highlights, translation, and neural read-aloud across every platform (Android, iOS, Windows, and Web), import EPUB or TXT editions whenever available.',
          isDownloaded: true,
        ),
      ],
    );
  }
}
