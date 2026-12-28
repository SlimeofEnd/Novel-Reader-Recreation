import 'dart:convert';
import 'dart:typed_data';

enum BookFormat { webNovel, epub, txt, pdf, cbz }

enum ReadingStatus { reading, planToRead, completed, paused }

enum HighlightColor { amber, mint, sky, rose }

class HighlightNote {
  HighlightNote({
    required this.id,
    required this.novelId,
    required this.chapterIndex,
    required this.paragraphIndex,
    required this.excerpt,
    this.note = '',
    this.color = HighlightColor.amber,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String novelId;
  final int chapterIndex;
  final int paragraphIndex;
  final String excerpt;
  String note;
  HighlightColor color;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'novelId': novelId,
        'chapterIndex': chapterIndex,
        'paragraphIndex': paragraphIndex,
        'excerpt': excerpt,
        'note': note,
        'color': color.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory HighlightNote.fromJson(Map<String, dynamic> json) => HighlightNote(
        id: json['id'] as String,
        novelId: json['novelId'] as String,
        chapterIndex: json['chapterIndex'] as int? ?? 0,
        paragraphIndex: json['paragraphIndex'] as int? ?? 0,
        excerpt: json['excerpt'] as String? ?? '',
        note: json['note'] as String? ?? '',
        color: HighlightColor.values.firstWhere(
          (e) => e.name == json['color'],
          orElse: () => HighlightColor.amber,
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class CharacterEntry {
  CharacterEntry({
    required this.id,
    required this.name,
    required this.role,
    this.description = '',
    this.pronoun = 'they',
    this.voiceLabel = 'Default Narrator',
    this.firstChapterIndex = 0,
  });

  final String id;
  String name;
  String role;
  String description;
  String pronoun; // he, she, they
  String voiceLabel;
  int firstChapterIndex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'description': description,
        'pronoun': pronoun,
        'voiceLabel': voiceLabel,
        'firstChapterIndex': firstChapterIndex,
      };

  factory CharacterEntry.fromJson(Map<String, dynamic> json) => CharacterEntry(
        id: json['id'] as String,
        name: json['name'] as String,
        role: json['role'] as String? ?? '',
        description: json['description'] as String? ?? '',
        pronoun: json['pronoun'] as String? ?? 'they',
        voiceLabel: json['voiceLabel'] as String? ?? 'Default Narrator',
        firstChapterIndex: json['firstChapterIndex'] as int? ?? 0,
      );
}

class Chapter {
  Chapter({
    required this.id,
    required this.index,
    required this.title,
    required this.content,
    this.translatedContent,
    this.sourceUrl,
    this.isDownloaded = true,
    this.isRead = false,
    this.isBookmarked = false,
    this.comicPagesBase64,
    this.wordCountOverride,
  });

  final String id;
  final int index;
  String title;
  String content;
  String? translatedContent;
  String? sourceUrl;
  bool isDownloaded;
  bool isRead;
  bool isBookmarked;
  List<String>? comicPagesBase64;
  int? wordCountOverride;

  int get wordCount {
    if (wordCountOverride != null) return wordCountOverride!;
    final trimmed = content.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  List<String> paragraphs({bool translated = false}) {
    final text = (translated && (translatedContent?.isNotEmpty ?? false))
        ? translatedContent!
        : content;
    return text
        .split(RegExp(r'\n\s*\n+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
  }

  Uint8List? decodeComicPage(int i) {
    if (comicPagesBase64 == null || i < 0 || i >= comicPagesBase64!.length) {
      return null;
    }
    return base64Decode(comicPagesBase64![i]);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'index': index,
        'title': title,
        'content': content,
        'translatedContent': translatedContent,
        'sourceUrl': sourceUrl,
        'isDownloaded': isDownloaded,
        'isRead': isRead,
        'isBookmarked': isBookmarked,
        'wordCountOverride': wordCountOverride,
      };

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
        id: json['id'] as String,
        index: json['index'] as int? ?? 0,
        title: json['title'] as String? ?? 'Chapter',
        content: json['content'] as String? ?? '',
        translatedContent: json['translatedContent'] as String?,
        sourceUrl: json['sourceUrl'] as String?,
        isDownloaded: json['isDownloaded'] as bool? ?? true,
        isRead: json['isRead'] as bool? ?? false,
        isBookmarked: json['isBookmarked'] as bool? ?? false,
        wordCountOverride: json['wordCountOverride'] as int?,
      );
}

class Novel {
  Novel({
    required this.id,
    required this.title,
    required this.author,
    required this.synopsis,
    this.translatedTitle,
    this.translatedSynopsis,
    this.coverAsset,
    this.coverUrl,
    this.coverColorHex = 0xFF2E3A59,
    this.sourceName = 'Local Library',
    this.sourceUrl,
    this.language = 'en',
    this.tocComplete = true,
    this.format = BookFormat.webNovel,
    this.status = ReadingStatus.reading,
    this.genres = const [],
    this.folderName,
    this.seriesName,
    this.seriesOrder,
    this.isRtl = false,
    this.isRemoved = false,
    this.removedAt,
    this.currentChapterIndex = 0,
    this.currentScrollOffset = 0,
    this.currentPageIndex = 0,
    this.sortOrder = 0,
    this.totalPagesInPdf,
    this.isClassic = false,
    this.lastReadAt,
    DateTime? addedAt,
    List<Chapter>? chapters,
    List<HighlightNote>? highlights,
    List<CharacterEntry>? characters,
  })  : addedAt = addedAt ?? DateTime.now(),
        chapters = chapters ?? [],
        highlights = highlights ?? [],
        characters = characters ?? [];

  final String id;
  String title;
  String author;
  String synopsis;
  String? translatedTitle;
  String? translatedSynopsis;
  String? coverAsset;
  String? coverUrl;
  int coverColorHex;
  String sourceName;
  String? sourceUrl;
  String language;
  bool tocComplete;
  BookFormat format;
  ReadingStatus status;
  List<String> genres;
  String? folderName;
  String? seriesName;
  int? seriesOrder;
  bool isRtl;
  bool isRemoved;
  DateTime? removedAt;
  int currentChapterIndex;
  double currentScrollOffset;
  int currentPageIndex;
  int sortOrder;
  int? totalPagesInPdf;
  bool isClassic;
  DateTime? lastReadAt;
  DateTime addedAt;
  List<Chapter> chapters;
  List<HighlightNote> highlights;
  List<CharacterEntry> characters;

  bool get isBook => format != BookFormat.webNovel;

  bool get isOnlineSource => sourceUrl != null && sourceUrl!.startsWith('http');

  int get downloadedCount => chapters.where((c) => c.isDownloaded).length;

  int get readCount => chapters.where((c) => c.isRead).length;

  int get unreadCount => chapters.length - readCount;

  double get progress {
    if (chapters.isEmpty) return 0;
    final done = (currentChapterIndex + (chapters[currentChapterIndex.clamp(0, chapters.length - 1)].isRead ? 1 : 0))
        .clamp(0, chapters.length);
    return (done / chapters.length).clamp(0.0, 1.0);
  }

  int get totalWords => chapters.fold(0, (sum, c) => sum + c.wordCount);

  String get displayTitle =>
      (translatedTitle?.isNotEmpty ?? false) ? translatedTitle! : title;

  String get displaySynopsis =>
      (translatedSynopsis?.isNotEmpty ?? false) ? translatedSynopsis! : synopsis;

  Chapter? get currentChapter {
    if (chapters.isEmpty) return null;
    final safe = currentChapterIndex.clamp(0, chapters.length - 1);
    return chapters[safe];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'synopsis': synopsis,
        'translatedTitle': translatedTitle,
        'translatedSynopsis': translatedSynopsis,
        'coverAsset': coverAsset,
        'coverUrl': coverUrl,
        'coverColorHex': coverColorHex,
        'sourceName': sourceName,
        'sourceUrl': sourceUrl,
        'language': language,
        'tocComplete': tocComplete,
        'format': format.name,
        'status': status.name,
        'genres': genres,
        'folderName': folderName,
        'seriesName': seriesName,
        'seriesOrder': seriesOrder,
        'isRtl': isRtl,
        'isRemoved': isRemoved,
        'removedAt': removedAt?.toIso8601String(),
        'currentChapterIndex': currentChapterIndex,
        'currentScrollOffset': currentScrollOffset,
        'currentPageIndex': currentPageIndex,
        'sortOrder': sortOrder,
        'totalPagesInPdf': totalPagesInPdf,
        'isClassic': isClassic,
        'lastReadAt': lastReadAt?.toIso8601String(),
        'addedAt': addedAt.toIso8601String(),
        'chapters': chapters.map((c) => c.toJson()).toList(),
        'highlights': highlights.map((h) => h.toJson()).toList(),
        'characters': characters.map((c) => c.toJson()).toList(),
      };

  factory Novel.fromJson(Map<String, dynamic> json) => Novel(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Untitled',
        author: json['author'] as String? ?? 'Unknown Author',
        synopsis: json['synopsis'] as String? ?? '',
        translatedTitle: json['translatedTitle'] as String?,
        translatedSynopsis: json['translatedSynopsis'] as String?,
        coverAsset: json['coverAsset'] as String?,
        coverUrl: json['coverUrl'] as String?,
        coverColorHex: json['coverColorHex'] as int? ?? 0xFF2E3A59,
        sourceName: json['sourceName'] as String? ?? 'Local Library',
        sourceUrl: json['sourceUrl'] as String?,
        language: json['language'] as String? ?? 'en',
        tocComplete: json['tocComplete'] as bool? ?? true,
        format: BookFormat.values.firstWhere(
          (e) => e.name == json['format'],
          orElse: () => BookFormat.webNovel,
        ),
        status: ReadingStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => ReadingStatus.reading,
        ),
        genres: (json['genres'] as List?)?.cast<String>() ?? const [],
        folderName: json['folderName'] as String?,
        seriesName: json['seriesName'] as String?,
        seriesOrder: json['seriesOrder'] as int?,
        isRtl: json['isRtl'] as bool? ?? false,
        isRemoved: json['isRemoved'] as bool? ?? false,
        removedAt: json['removedAt'] != null
            ? DateTime.tryParse(json['removedAt'] as String)
            : null,
        currentChapterIndex: json['currentChapterIndex'] as int? ?? 0,
        currentScrollOffset:
            (json['currentScrollOffset'] as num?)?.toDouble() ?? 0,
        currentPageIndex: json['currentPageIndex'] as int? ?? 0,
        sortOrder: json['sortOrder'] as int? ?? 0,
        totalPagesInPdf: json['totalPagesInPdf'] as int?,
        isClassic: json['isClassic'] as bool? ?? false,
        lastReadAt: json['lastReadAt'] != null
            ? DateTime.tryParse(json['lastReadAt'] as String)
            : null,
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
            DateTime.now(),
        chapters: (json['chapters'] as List?)
                ?.map((e) => Chapter.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        highlights: (json['highlights'] as List?)
                ?.map((e) => HighlightNote.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        characters: (json['characters'] as List?)
                ?.map((e) => CharacterEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
