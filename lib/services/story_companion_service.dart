import '../models/novel.dart';

class StoryRecapResult {
  const StoryRecapResult({
    required this.throughChapterTitle,
    required this.chapterSummaries,
    required this.visibleCharacters,
    required this.recurringPlaces,
  });

  final String throughChapterTitle;
  final List<({int index, String title, String summary})> chapterSummaries;
  final List<CharacterEntry> visibleCharacters;
  final List<String> recurringPlaces;
}

class StoryCompanionService {
  /// Generates a strictly spoiler-free recap using ONLY chapters <= [upToChapterIndex].
  StoryRecapResult buildSpoilerFreeRecap(Novel novel, int upToChapterIndex) {
    if (novel.chapters.isEmpty) {
      return const StoryRecapResult(
        throughChapterTitle: 'No chapters',
        chapterSummaries: [],
        visibleCharacters: [],
        recurringPlaces: [],
      );
    }

    final safeMax = upToChapterIndex.clamp(0, novel.chapters.length - 1);
    final seenChapters = novel.chapters.sublist(0, safeMax + 1);

    final summaries = <({int index, String title, String summary})>[];
    final combinedText = StringBuffer();

    for (final ch in seenChapters) {
      combinedText.writeln(ch.content);
      final paras = ch.paragraphs();
      final snippet = paras.isEmpty
          ? 'Chapter not downloaded yet.'
          : _condenseParagraphs(paras);
      summaries.add((index: ch.index, title: ch.title, summary: snippet));
    }

    final characters = novel.characters
        .where((c) => c.firstChapterIndex <= safeMax)
        .toList();

    final places = _extractPlaces(combinedText.toString());

    return StoryRecapResult(
      throughChapterTitle: seenChapters.last.title,
      chapterSummaries: summaries,
      visibleCharacters: characters,
      recurringPlaces: places,
    );
  }

  /// Answers a question strictly against text seen up to [upToChapterIndex].
  String askSpoilerFree(Novel novel, int upToChapterIndex, String question) {
    final q = question.trim().toLowerCase();
    if (q.isEmpty || novel.chapters.isEmpty) {
      return 'Ask about a character, place, or event from chapters you have already reached.';
    }

    final safeMax = upToChapterIndex.clamp(0, novel.chapters.length - 1);
    final keywords = q
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3 && !_stopWords.contains(w))
        .toSet();

    // Check characters first
    for (final c in novel.characters.where((c) => c.firstChapterIndex <= safeMax)) {
      if (c.name.toLowerCase().split(' ').any((part) => keywords.contains(part))) {
        return '${c.name} (${c.role}, ${c.pronoun}): ${c.description.isEmpty ? "Introduced in chapter ${c.firstChapterIndex + 1}." : c.description}';
      }
    }

    final hits = <({int score, int chapter, String text})>[];
    for (final ch in novel.chapters.sublist(0, safeMax + 1)) {
      for (final p in ch.paragraphs()) {
        final lower = p.toLowerCase();
        int score = 0;
        for (final k in keywords) {
          if (lower.contains(k)) score++;
        }
        if (score > 0) {
          hits.add((score: score, chapter: ch.index + 1, text: p));
        }
      }
    }

    if (hits.isEmpty) {
      return 'Nothing matching "$question" appeared in chapters 1–${safeMax + 1}. (Chapters ahead are hidden to keep this spoiler-free.)';
    }

    hits.sort((a, b) => b.score.compareTo(a.score));
    final best = hits.first;
    final excerpt = best.text.length > 220
        ? '${best.text.substring(0, 217)}...'
        : best.text;
    return 'From Chapter ${best.chapter} (spoiler-free):\n"$excerpt"';
  }

  String _condenseParagraphs(List<String> paras) {
    final first = paras.first;
    final last = paras.length > 1 ? paras.last : '';
    String trimLine(String s) => s.length > 140 ? '${s.substring(0, 137)}...' : s;
    if (last.isEmpty) return trimLine(first);
    return '${trimLine(first)}  …  ${trimLine(last)}';
  }

  List<String> _extractPlaces(String text) {
    final placeWords = [
      'archway',
      'archive',
      'citadel',
      'pavilion',
      'ridge',
      'observatory',
      'harbor',
      'cove',
      'west wing',
      'meadow',
      'manor',
      'pond',
      'fjord',
    ];
    final lower = text.toLowerCase();
    final found = <String>[];
    for (final word in placeWords) {
      if (lower.contains(word)) {
        found.add(word[0].toUpperCase() + word.substring(1));
      }
    }
    return found.take(6).toList();
  }

  static const _stopWords = {
    'what',
    'when',
    'where',
    'which',
    'with',
    'that',
    'this',
    'from',
    'does',
    'have',
    'about',
    'happened',
    'again',
    'tell',
    'remind',
  };
}
