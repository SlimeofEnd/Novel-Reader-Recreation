import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/novel.dart';
import '../models/reader_settings.dart';
import '../models/study_models.dart';

class StorageSnapshot {
  StorageSnapshot({
    required this.novels,
    required this.settings,
    required this.vocab,
    required this.termReplacements,
    required this.sessions,
    required this.ttsSessionsCount,
    required this.importsCount,
  });

  final List<Novel> novels;
  final ReaderSettings settings;
  final List<VocabWord> vocab;
  final List<TermReplacement> termReplacements;
  final List<ReadingSession> sessions;
  final int ttsSessionsCount;
  final int importsCount;
}

class StorageService {
  static const _kNovels = 'lumenshelf_novels_v1';
  static const _kSettings = 'lumenshelf_settings_v1';
  static const _kVocab = 'lumenshelf_vocab_v1';
  static const _kTerms = 'lumenshelf_terms_v1';
  static const _kSessions = 'lumenshelf_sessions_v1';
  static const _kTtsCount = 'lumenshelf_tts_count_v1';
  static const _kImportCount = 'lumenshelf_import_count_v1';

  Future<StorageSnapshot?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final novelsRaw = prefs.getString(_kNovels);
    if (novelsRaw == null || novelsRaw.isEmpty) {
      return null;
    }
    try {
      final novelsJson = jsonDecode(novelsRaw) as List;
      final novels = novelsJson
          .map((e) => Novel.fromJson(e as Map<String, dynamic>))
          .toList();

      final settingsRaw = prefs.getString(_kSettings);
      final settings = settingsRaw != null
          ? ReaderSettings.fromJson(
              jsonDecode(settingsRaw) as Map<String, dynamic>,
            )
          : ReaderSettings();

      final vocabRaw = prefs.getString(_kVocab);
      final vocab = vocabRaw != null
          ? (jsonDecode(vocabRaw) as List)
              .map((e) => VocabWord.fromJson(e as Map<String, dynamic>))
              .toList()
          : <VocabWord>[];

      final termsRaw = prefs.getString(_kTerms);
      final terms = termsRaw != null
          ? (jsonDecode(termsRaw) as List)
              .map((e) => TermReplacement.fromJson(e as Map<String, dynamic>))
              .toList()
          : <TermReplacement>[];

      final sessionsRaw = prefs.getString(_kSessions);
      final sessions = sessionsRaw != null
          ? (jsonDecode(sessionsRaw) as List)
              .map((e) => ReadingSession.fromJson(e as Map<String, dynamic>))
              .toList()
          : <ReadingSession>[];

      return StorageSnapshot(
        novels: novels,
        settings: settings,
        vocab: vocab,
        termReplacements: terms,
        sessions: sessions,
        ttsSessionsCount: prefs.getInt(_kTtsCount) ?? 0,
        importsCount: prefs.getInt(_kImportCount) ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveNovels(List<Novel> novels) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kNovels,
      jsonEncode(novels.map((n) => n.toJson()).toList()),
    );
  }

  Future<void> saveSettings(ReaderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<void> saveVocab(List<VocabWord> vocab) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kVocab,
      jsonEncode(vocab.map((v) => v.toJson()).toList()),
    );
  }

  Future<void> saveTerms(List<TermReplacement> terms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTerms,
      jsonEncode(terms.map((t) => t.toJson()).toList()),
    );
  }

  Future<void> saveSessions(List<ReadingSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSessions,
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> saveCounters(int ttsCount, int importCount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTtsCount, ttsCount);
    await prefs.setInt(_kImportCount, importCount);
  }

  /// Creates a portable JSON backup string.
  /// [scope] can be `'all'`, `'novels'`, or `'books'`.
  String exportBackupJson({
    required List<Novel> novels,
    required ReaderSettings settings,
    required List<VocabWord> vocab,
    required List<TermReplacement> terms,
    required List<ReadingSession> sessions,
    String scope = 'all',
  }) {
    final filtered = novels.where((n) {
      if (scope == 'novels') return !n.isBook;
      if (scope == 'books') return n.isBook;
      return true;
    }).toList();

    return const JsonEncoder.withIndent('  ').convert({
      'app': 'LumenShelf',
      'schemaVersion': 1,
      'scope': scope,
      'exportedAt': DateTime.now().toIso8601String(),
      'novels': filtered.map((n) => n.toJson()).toList(),
      'settings': scope == 'all' ? settings.toJson() : null,
      'vocab': scope == 'all' ? vocab.map((v) => v.toJson()).toList() : null,
      'terms': scope == 'all' ? terms.map((t) => t.toJson()).toList() : null,
      'sessions':
          scope == 'all' ? sessions.map((s) => s.toJson()).toList() : null,
    });
  }

  Map<String, dynamic> decodeBackupJson(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    if (!map.containsKey('novels')) {
      throw const FormatException('Invalid LumenShelf backup file.');
    }
    return map;
  }
}
