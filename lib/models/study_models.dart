class VocabWord {
  VocabWord({
    required this.id,
    required this.word,
    required this.definition,
    this.partOfSpeech = '',
    this.contextSentence = '',
    this.novelTitle = '',
    this.masteryLevel = 0,
    DateTime? savedAt,
  }) : savedAt = savedAt ?? DateTime.now();

  final String id;
  final String word;
  final String definition;
  final String partOfSpeech;
  final String contextSentence;
  final String novelTitle;
  int masteryLevel; // 0..3
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'definition': definition,
        'partOfSpeech': partOfSpeech,
        'contextSentence': contextSentence,
        'novelTitle': novelTitle,
        'masteryLevel': masteryLevel,
        'savedAt': savedAt.toIso8601String(),
      };

  factory VocabWord.fromJson(Map<String, dynamic> json) => VocabWord(
        id: json['id'] as String,
        word: json['word'] as String,
        definition: json['definition'] as String? ?? '',
        partOfSpeech: json['partOfSpeech'] as String? ?? '',
        contextSentence: json['contextSentence'] as String? ?? '',
        novelTitle: json['novelTitle'] as String? ?? '',
        masteryLevel: json['masteryLevel'] as int? ?? 0,
        savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class TermReplacement {
  TermReplacement({
    required this.id,
    required this.source,
    required this.replacement,
    this.caseSensitive = false,
  });

  final String id;
  String source;
  String replacement;
  bool caseSensitive;

  String apply(String input) {
    if (source.isEmpty) return input;
    return input.replaceAll(
      RegExp(RegExp.escape(source), caseSensitive: caseSensitive),
      replacement,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'replacement': replacement,
        'caseSensitive': caseSensitive,
      };

  factory TermReplacement.fromJson(Map<String, dynamic> json) =>
      TermReplacement(
        id: json['id'] as String,
        source: json['source'] as String,
        replacement: json['replacement'] as String? ?? '',
        caseSensitive: json['caseSensitive'] as bool? ?? false,
      );
}

class ReadingSession {
  ReadingSession({
    required this.dateKey, // yyyy-MM-dd
    this.minutesRead = 0,
    this.wordsRead = 0,
    this.chaptersFinished = 0,
  });

  final String dateKey;
  int minutesRead;
  int wordsRead;
  int chaptersFinished;

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'minutesRead': minutesRead,
        'wordsRead': wordsRead,
        'chaptersFinished': chaptersFinished,
      };

  factory ReadingSession.fromJson(Map<String, dynamic> json) => ReadingSession(
        dateKey: json['dateKey'] as String,
        minutesRead: json['minutesRead'] as int? ?? 0,
        wordsRead: json['wordsRead'] as int? ?? 0,
        chaptersFinished: json['chaptersFinished'] as int? ?? 0,
      );
}

class CircleNote {
  CircleNote({
    required this.id,
    required this.author,
    required this.chapterNumber,
    required this.text,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String author;
  final int chapterNumber;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'chapterNumber': chapterNumber,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CircleNote.fromJson(Map<String, dynamic> json) => CircleNote(
        id: json['id'] as String,
        author: json['author'] as String,
        chapterNumber: json['chapterNumber'] as int? ?? 1,
        text: json['text'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class LampCircle {
  LampCircle({
    required this.id,
    required this.name,
    required this.emblem,
    required this.bookTitle,
    required this.memberCount,
    required this.milestoneChapter,
    required this.myChapter,
    required this.notes,
    this.joined = false,
  });

  final String id;
  final String name;
  final String emblem;
  final String bookTitle;
  int memberCount;
  int milestoneChapter;
  int myChapter;
  final List<CircleNote> notes;
  bool joined;
}

class OpdsEntry {
  const OpdsEntry({
    required this.title,
    required this.author,
    required this.summary,
    required this.linkUrl,
    this.isCatalog = false,
    this.coverUrl,
  });

  final String title;
  final String author;
  final String summary;
  final String linkUrl;
  final bool isCatalog;
  final String? coverUrl;
}
