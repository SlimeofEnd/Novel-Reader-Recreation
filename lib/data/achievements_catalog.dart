import 'package:material_ui/material_ui.dart';

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.targetValue,
    required this.metric,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final IconData icon;
  final int targetValue;
  final String metric; // chapters, minutes, words, books, highlights, vocab, streak, tts, imports
}

class ReaderRankInfo {
  const ReaderRankInfo({
    required this.rankIndex,
    required this.rankName,
    required this.levelInRank,
    required this.overallLevel,
    required this.progressToNext,
    required this.totalMinutes,
    required this.nextLevelMinutes,
  });

  final int rankIndex; // 0..8
  final String rankName;
  final int levelInRank; // 1..9
  final int overallLevel; // 1..81
  final double progressToNext; // 0..1
  final int totalMinutes;
  final int nextLevelMinutes;
}

const List<String> kArcRanks = [
  'Spark',
  'Page Turner',
  'Bookmark',
  'Folio',
  'Shelf Keeper',
  'Chronicler',
  'Curator',
  'Sage',
  'Luminary',
];

ReaderRankInfo computeReaderRank(int totalMinutes) {
  // 9 ranks × 9 levels = 81 levels. Smooth curve starting briskly so users see progress.
  final minutes = totalMinutes < 0 ? 0 : totalMinutes;
  int overall = 1;
  int consumed = 0;
  int step = 20;
  for (int lvl = 1; lvl < 81; lvl++) {
    if (minutes >= consumed + step) {
      consumed += step;
      overall = lvl + 1;
      step = 20 + (lvl * 6);
    } else {
      break;
    }
  }
  final rankIdx = ((overall - 1) ~/ 9).clamp(0, kArcRanks.length - 1);
  final levelInRank = ((overall - 1) % 9) + 1;
  final progress = overall >= 81
      ? 1.0
      : ((minutes - consumed) / step).clamp(0.0, 1.0);
  return ReaderRankInfo(
    rankIndex: rankIdx,
    rankName: kArcRanks[rankIdx],
    levelInRank: levelInRank,
    overallLevel: overall,
    progressToNext: progress,
    totalMinutes: minutes,
    nextLevelMinutes: consumed + step,
  );
}

final List<AchievementDef> kAchievementsCatalog = [
  // Chapters (10)
  const AchievementDef(id: 'ch_1', title: 'First Page', description: 'Finish your first chapter', category: 'Reading', icon: Icons.auto_stories, targetValue: 1, metric: 'chapters'),
  const AchievementDef(id: 'ch_3', title: 'Warming Up', description: 'Finish 3 chapters', category: 'Reading', icon: Icons.menu_book, targetValue: 3, metric: 'chapters'),
  const AchievementDef(id: 'ch_5', title: 'Chapter Chaser', description: 'Finish 5 chapters', category: 'Reading', icon: Icons.bookmark_added, targetValue: 5, metric: 'chapters'),
  const AchievementDef(id: 'ch_10', title: 'Turning Leaves', description: 'Finish 10 chapters', category: 'Reading', icon: Icons.import_contacts, targetValue: 10, metric: 'chapters'),
  const AchievementDef(id: 'ch_25', title: 'Volume Clear', description: 'Finish 25 chapters', category: 'Reading', icon: Icons.library_books, targetValue: 25, metric: 'chapters'),
  const AchievementDef(id: 'ch_50', title: 'Half Century', description: 'Finish 50 chapters', category: 'Reading', icon: Icons.chrome_reader_mode, targetValue: 50, metric: 'chapters'),
  const AchievementDef(id: 'ch_100', title: 'Centurion', description: 'Finish 100 chapters', category: 'Reading', icon: Icons.military_tech, targetValue: 100, metric: 'chapters'),
  const AchievementDef(id: 'ch_250', title: 'Binge Master', description: 'Finish 250 chapters', category: 'Reading', icon: Icons.bolt, targetValue: 250, metric: 'chapters'),
  const AchievementDef(id: 'ch_500', title: 'Serial Devourer', description: 'Finish 500 chapters', category: 'Reading', icon: Icons.whatshot, targetValue: 500, metric: 'chapters'),
  const AchievementDef(id: 'ch_1000', title: 'Thousand Scrolls', description: 'Finish 1,000 chapters', category: 'Reading', icon: Icons.workspace_premium, targetValue: 1000, metric: 'chapters'),

  // Time Read (9)
  const AchievementDef(id: 'min_15', title: 'Tea Break', description: 'Read for 15 minutes total', category: 'Time', icon: Icons.local_cafe, targetValue: 15, metric: 'minutes'),
  const AchievementDef(id: 'min_60', title: 'First Hour', description: 'Read for 1 hour total', category: 'Time', icon: Icons.schedule, targetValue: 60, metric: 'minutes'),
  const AchievementDef(id: 'min_180', title: 'Evening Escape', description: 'Read for 3 hours total', category: 'Time', icon: Icons.bedtime, targetValue: 180, metric: 'minutes'),
  const AchievementDef(id: 'min_300', title: 'Five-Hour Lamp', description: 'Read for 5 hours total', category: 'Time', icon: Icons.lightbulb, targetValue: 300, metric: 'minutes'),
  const AchievementDef(id: 'min_600', title: 'Deep Immersion', description: 'Read for 10 hours total', category: 'Time', icon: Icons.hourglass_bottom, targetValue: 600, metric: 'minutes'),
  const AchievementDef(id: 'min_1500', title: 'Twenty-Five Hours', description: 'Read for 25 hours total', category: 'Time', icon: Icons.nights_stay, targetValue: 1500, metric: 'minutes'),
  const AchievementDef(id: 'min_3000', title: 'Night Owl Elite', description: 'Read for 50 hours total', category: 'Time', icon: Icons.dark_mode, targetValue: 3000, metric: 'minutes'),
  const AchievementDef(id: 'min_6000', title: 'Hundred Hours', description: 'Read for 100 hours total', category: 'Time', icon: Icons.star, targetValue: 6000, metric: 'minutes'),
  const AchievementDef(id: 'min_15000', title: 'Timeless Reader', description: 'Read for 250 hours total', category: 'Time', icon: Icons.all_inclusive, targetValue: 15000, metric: 'minutes'),

  // Words Read (8)
  const AchievementDef(id: 'wd_1k', title: 'First Thousand', description: 'Read 1,000 words', category: 'Words', icon: Icons.text_fields, targetValue: 1000, metric: 'words'),
  const AchievementDef(id: 'wd_5k', title: 'Short Story', description: 'Read 5,000 words', category: 'Words', icon: Icons.article, targetValue: 5000, metric: 'words'),
  const AchievementDef(id: 'wd_10k', title: 'Novelette', description: 'Read 10,000 words', category: 'Words', icon: Icons.description, targetValue: 10000, metric: 'words'),
  const AchievementDef(id: 'wd_25k', title: 'Novella Reader', description: 'Read 25,000 words', category: 'Words', icon: Icons.notes, targetValue: 25000, metric: 'words'),
  const AchievementDef(id: 'wd_50k', title: 'Full Novel', description: 'Read 50,000 words', category: 'Words', icon: Icons.book, targetValue: 50000, metric: 'words'),
  const AchievementDef(id: 'wd_100k', title: 'Epic Tome', description: 'Read 100,000 words', category: 'Words', icon: Icons.auto_awesome, targetValue: 100000, metric: 'words'),
  const AchievementDef(id: 'wd_500k', title: 'Trilogy Tier', description: 'Read 500,000 words', category: 'Words', icon: Icons.diamond, targetValue: 500000, metric: 'words'),
  const AchievementDef(id: 'wd_1m', title: 'Million Words', description: 'Read 1,000,000 words', category: 'Words', icon: Icons.emoji_events, targetValue: 1000000, metric: 'words'),

  // Streaks (6)
  const AchievementDef(id: 'str_2', title: 'Two-Day Spark', description: 'Keep a 2-day streak', category: 'Streaks', icon: Icons.local_fire_department, targetValue: 2, metric: 'streak'),
  const AchievementDef(id: 'str_3', title: 'Steady Flame', description: 'Keep a 3-day streak', category: 'Streaks', icon: Icons.local_fire_department, targetValue: 3, metric: 'streak'),
  const AchievementDef(id: 'str_7', title: 'Full Week', description: 'Keep a 7-day reading streak', category: 'Streaks', icon: Icons.calendar_today, targetValue: 7, metric: 'streak'),
  const AchievementDef(id: 'str_14', title: 'Fortnight Habit', description: 'Keep a 14-day streak', category: 'Streaks', icon: Icons.date_range, targetValue: 14, metric: 'streak'),
  const AchievementDef(id: 'str_30', title: 'Monthly Ritual', description: 'Keep a 30-day streak', category: 'Streaks', icon: Icons.event_available, targetValue: 30, metric: 'streak'),
  const AchievementDef(id: 'str_100', title: 'Unbroken Lamp', description: 'Keep a 100-day streak', category: 'Streaks', icon: Icons.verified, targetValue: 100, metric: 'streak'),

  // Shelf & Books (6)
  const AchievementDef(id: 'bk_1', title: 'Shelf Starter', description: 'Collect 1 title on your shelf', category: 'Library', icon: Icons.shelves, targetValue: 1, metric: 'books'),
  const AchievementDef(id: 'bk_3', title: 'Stack Builder', description: 'Collect 3 titles on your shelf', category: 'Library', icon: Icons.collections_bookmark, targetValue: 3, metric: 'books'),
  const AchievementDef(id: 'bk_5', title: 'Personal Nook', description: 'Collect 5 titles on your shelf', category: 'Library', icon: Icons.inventory_2, targetValue: 5, metric: 'books'),
  const AchievementDef(id: 'bk_10', title: 'Curator', description: 'Collect 10 titles on your shelf', category: 'Library', icon: Icons.local_library, targetValue: 10, metric: 'books'),
  const AchievementDef(id: 'bk_25', title: 'Grand Shelf', description: 'Collect 25 titles on your shelf', category: 'Library', icon: Icons.account_balance, targetValue: 25, metric: 'books'),
  const AchievementDef(id: 'bk_50', title: 'Archive Keeper', description: 'Collect 50 titles on your shelf', category: 'Library', icon: Icons.domain, targetValue: 50, metric: 'books'),

  // Highlights & Notes (5)
  const AchievementDef(id: 'hl_1', title: 'Margin Mark', description: 'Save your first highlight', category: 'Notes', icon: Icons.border_color, targetValue: 1, metric: 'highlights'),
  const AchievementDef(id: 'hl_5', title: 'Quote Collector', description: 'Save 5 highlights or notes', category: 'Notes', icon: Icons.format_quote, targetValue: 5, metric: 'highlights'),
  const AchievementDef(id: 'hl_15', title: 'Notebook Crafter', description: 'Save 15 highlights or notes', category: 'Notes', icon: Icons.edit_note, targetValue: 15, metric: 'highlights'),
  const AchievementDef(id: 'hl_50', title: 'Scholarly Eye', description: 'Save 50 highlights or notes', category: 'Notes', icon: Icons.sticky_note_2, targetValue: 50, metric: 'highlights'),
  const AchievementDef(id: 'hl_100', title: 'Annotated Life', description: 'Save 100 highlights or notes', category: 'Notes', icon: Icons.history_edu, targetValue: 100, metric: 'highlights'),

  // Vocabulary (5)
  const AchievementDef(id: 'vb_1', title: 'Word Finder', description: 'Save 1 vocabulary word', category: 'Vocab', icon: Icons.spellcheck, targetValue: 1, metric: 'vocab'),
  const AchievementDef(id: 'vb_5', title: 'Lexicon Seed', description: 'Save 5 vocabulary words', category: 'Vocab', icon: Icons.translate, targetValue: 5, metric: 'vocab'),
  const AchievementDef(id: 'vb_15', title: 'Glossarist', description: 'Save 15 vocabulary words', category: 'Vocab', icon: Icons.menu_book_outlined, targetValue: 15, metric: 'vocab'),
  const AchievementDef(id: 'vb_40', title: 'Polyglot Path', description: 'Save 40 vocabulary words', category: 'Vocab', icon: Icons.school, targetValue: 40, metric: 'vocab'),
  const AchievementDef(id: 'vb_100', title: 'Living Dictionary', description: 'Save 100 vocabulary words', category: 'Vocab', icon: Icons.psychology, targetValue: 100, metric: 'vocab'),

  // Audio / TTS (3)
  const AchievementDef(id: 'tts_1', title: 'First Listen', description: 'Play a chapter with read-aloud', category: 'Audio', icon: Icons.headphones, targetValue: 1, metric: 'tts'),
  const AchievementDef(id: 'tts_5', title: 'Commuter Ear', description: 'Start 5 narration sessions', category: 'Audio', icon: Icons.graphic_eq, targetValue: 5, metric: 'tts'),
  const AchievementDef(id: 'tts_20', title: 'Audiobook Fan', description: 'Start 20 narration sessions', category: 'Audio', icon: Icons.record_voice_over, targetValue: 20, metric: 'tts'),

  // Imports (3)
  const AchievementDef(id: 'imp_1', title: 'Own Link', description: 'Import 1 web novel or local file', category: 'Import', icon: Icons.download_done, targetValue: 1, metric: 'imports'),
  const AchievementDef(id: 'imp_5', title: 'Wayfarer', description: 'Import 5 titles', category: 'Import', icon: Icons.cloud_download, targetValue: 5, metric: 'imports'),
  const AchievementDef(id: 'imp_15', title: 'Master Harvester', description: 'Import 15 titles', category: 'Import', icon: Icons.offline_pin, targetValue: 15, metric: 'imports'),
];
