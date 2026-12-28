import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/study_models.dart';

class OpdsService {
  final http.Client _client;
  OpdsService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<OpdsEntry>> fetchFeed(String rawUrl) async {
    final uri = Uri.parse(rawUrl.trim());
    final res = await _client.get(uri, headers: const {
      'Accept': 'application/atom+xml,application/xml,text/xml',
    }).timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('OPDS server returned HTTP ${res.statusCode}.');
    }

    return parseAtomXml(res.body, uri);
  }

  List<OpdsEntry> parseAtomXml(String xmlRaw, Uri baseUri) {
    final doc = XmlDocument.parse(xmlRaw);
    final entries = <OpdsEntry>[];

    for (final entry in doc.findAllElements('entry')) {
      final title = entry.getElement('title')?.innerText.trim() ?? 'Untitled';
      final author = entry
              .getElement('author')
              ?.getElement('name')
              ?.innerText
              .trim() ??
          'Catalog Entry';
      final summary = entry.getElement('summary')?.innerText.trim() ??
          entry.getElement('content')?.innerText.trim() ??
          '';

      String? linkHref;
      bool isCatalog = false;
      String? coverUrl;

      for (final link in entry.findElements('link')) {
        final rel = link.getAttribute('rel') ?? '';
        final type = link.getAttribute('type') ?? '';
        final href = link.getAttribute('href');
        if (href == null || href.isEmpty) continue;
        final resolved = baseUri.resolve(href).toString();
        if (rel.contains('image') || type.startsWith('image/')) {
          coverUrl ??= resolved;
        } else if (type.contains('application/atom+xml')) {
          linkHref ??= resolved;
          isCatalog = true;
        } else if (rel.contains('acquisition') ||
            type.contains('epub') ||
            type.contains('text/plain')) {
          linkHref = resolved;
          isCatalog = false;
        }
      }

      if (linkHref != null) {
        entries.add(OpdsEntry(
          title: title,
          author: author,
          summary: summary,
          linkUrl: linkHref,
          isCatalog: isCatalog,
          coverUrl: coverUrl,
        ));
      }
    }
    return entries;
  }
}
