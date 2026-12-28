import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/offline_dictionary.dart';
import '../models/reader_settings.dart';

class DictionaryLookupResult {
  const DictionaryLookupResult({
    required this.word,
    required this.partOfSpeech,
    required this.definition,
    this.fromNetwork = false,
  });

  final String word;
  final String partOfSpeech;
  final String definition;
  final bool fromNetwork;
}

class TranslationService {
  final http.Client _client;
  TranslationService({http.Client? client}) : _client = client ?? http.Client();

  Future<DictionaryLookupResult> lookupWord(String rawWord) async {
    final cleaned = rawWord.toLowerCase().replaceAll(RegExp(r"[^a-z'-]"), '').trim();
    if (cleaned.isEmpty) {
      return const DictionaryLookupResult(
        word: '',
        partOfSpeech: '',
        definition: 'Select a word to view its definition.',
      );
    }

    // 1. Check built-in offline dictionary first for instant response
    final local = kOfflineDictionary[cleaned];
    if (local != null) {
      return DictionaryLookupResult(
        word: cleaned,
        partOfSpeech: local.partOfSpeech,
        definition: local.definition,
      );
    }

    // 2. Try Free Dictionary API
    try {
      final uri = Uri.parse(
        'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(cleaned)}',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List;
        if (data.isNotEmpty) {
          final meanings = (data.first['meanings'] as List?) ?? [];
          if (meanings.isNotEmpty) {
            final first = meanings.first as Map<String, dynamic>;
            final pos = first['partOfSpeech']?.toString() ?? 'word';
            final defs = (first['definitions'] as List?) ?? [];
            final defText = defs.isNotEmpty
                ? (defs.first['definition']?.toString() ?? '')
                : '';
            if (defText.isNotEmpty) {
              return DictionaryLookupResult(
                word: cleaned,
                partOfSpeech: pos,
                definition: defText,
                fromNetwork: true,
              );
            }
          }
        }
      }
    } catch (_) {
      // Fall through to graceful offline message
    }

    return DictionaryLookupResult(
      word: cleaned,
      partOfSpeech: 'note',
      definition:
          'No cached entry found for "$cleaned". Save it to your Vocabulary Notebook with your own meaning, or connect online to fetch definitions.',
    );
  }

  Future<String> translateText({
    required String text,
    required ReaderSettings settings,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';

    if (settings.translationProvider == TranslationProvider.openAiCompatible &&
        settings.aiApiKey.trim().isNotEmpty) {
      return _translateOpenAiCompatible(trimmed, settings);
    }

    if (settings.translationProvider == TranslationProvider.gemini &&
        settings.aiApiKey.trim().isNotEmpty) {
      return _translateGemini(trimmed, settings);
    }

    // Default free MyMemory endpoint (no key required)
    final sourceLang = settings.sourceLanguageCode == 'auto'
        ? 'en'
        : settings.sourceLanguageCode;
    final targetLang = settings.targetLanguageCode == sourceLang
        ? 'es'
        : settings.targetLanguageCode;

    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': trimmed.length > 480 ? trimmed.substring(0, 480) : trimmed,
      'langpair': '$sourceLang|$targetLang',
    });

    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      final translated =
          (map['responseData'] as Map<String, dynamic>?)?['translatedText']
              ?.toString();
      if (translated != null && translated.isNotEmpty) {
        return translated;
      }
    }
    throw Exception(
      'Translation request failed. Check network access or configure an AI API key in Settings.',
    );
  }

  Future<String> _translateOpenAiCompatible(
    String text,
    ReaderSettings settings,
  ) async {
    final res = await _client
        .post(
          Uri.parse(settings.aiEndpoint.trim()),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${settings.aiApiKey.trim()}',
          },
          body: jsonEncode({
            'model': settings.aiModel.trim(),
            'messages': [
              {
                'role': 'system',
                'content':
                    'Translate the following fiction passage cleanly into ${settings.targetLanguage}. Preserve tone, dialogue punctuation, and paragraph breaks. Return only the translation.',
              },
              {'role': 'user', 'content': text},
            ],
            'temperature': 0.2,
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('AI translation HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    final content = choices?.first['message']['content']?.toString();
    if (content == null || content.isEmpty) {
      throw Exception('Empty response from translation endpoint.');
    }
    return content.trim();
  }

  Future<String> _translateGemini(String text, ReaderSettings settings) async {
    final model = settings.aiModel.trim().isEmpty
        ? 'gemini-2.0-flash'
        : settings.aiModel.trim();
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${settings.aiApiKey.trim()}',
    );
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {
                    'text':
                        'Translate cleanly into ${settings.targetLanguage}. Preserve literary style and paragraph breaks. Return only the translation.\n\n$text',
                  }
                ]
              }
            ],
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Gemini translation HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    final content =
        candidates?.first['content']['parts'][0]['text']?.toString();
    if (content == null || content.isEmpty) {
      throw Exception('Empty response from Gemini.');
    }
    return content.trim();
  }
}
