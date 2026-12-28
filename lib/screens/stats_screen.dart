import 'package:material_ui/material_ui.dart';
import '../data/achievements_catalog.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  void _showYearCard(BuildContext context) {
    final c = controller;
    final p = palette;
    final hours = (c.totalMinutesRead / 60).toStringAsFixed(1);
    final rank = c.readerRank;

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E2233), Color(0xFF2D2119)],
            ),
            border: Border.all(color: const Color(0xFFE5A955), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/app_icon.jpg', width: 54, height: 54),
              ),
              const SizedBox(height: 12),
              const Text(
                '2026 READER CARD',
                style: TextStyle(
                  color: Color(0xFFE5A955),
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${rank.rankName} · Lv ${rank.levelInRank}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CardStat('$hours h', 'Read'),
                  _CardStat('${c.totalChaptersRead}', 'Chapters'),
                  _CardStat('${c.currentStreak} d', 'Streak'),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${(c.totalWordsRead / 1000).toStringAsFixed(1)}k words explored on LumenShelf',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12.5),
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: p.accent),
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = palette;
    final rank = c.readerRank;
    final unlocked = kAchievementsCatalog
        .where((a) => c.metricValue(a.metric) >= a.targetValue)
        .length;
    final recent = c.sessions.length > 10
        ? c.sessions.sublist(c.sessions.length - 10)
        : c.sessions;
    final maxMin = recent.fold<int>(
      1,
      (m, s) => s.minutesRead > m ? s.minutesRead : m,
    );
    final removed = c.removedNovels;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stats',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Progress, reader tiers, badges & shelf history',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accentSoft,
                  foregroundColor: p.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  side: BorderSide(color: p.accent.withValues(alpha: 0.4)),
                ),
                onPressed: () => _showYearCard(context),
                icon: const Icon(Icons.style_outlined, size: 17),
                label: const Text('Year Card'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Reader tier card (9 ranks × 9 levels)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.workspace_premium, color: p.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${rank.rankName} · Level ${rank.levelInRank}',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Tier ${rank.rankIndex + 1} of 9  ·  Overall ${rank.overallLevel}/81',
                              style: TextStyle(color: p.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: rank.progressToNext,
                      minHeight: 8,
                      backgroundColor: p.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation(p.accent),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${rank.totalMinutes} min read · next level at ${rank.nextLevelMinutes} min',
                    style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          // 4 core KPI cards
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.sizeOf(context).width >= 680 ? 4 : 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _KpiTile(
                label: 'Time Read',
                value: '${(c.totalMinutesRead / 60).toStringAsFixed(1)}h',
                icon: Icons.schedule,
                palette: p,
              ),
              _KpiTile(
                label: 'Chapters',
                value: '${c.totalChaptersRead}',
                icon: Icons.auto_stories,
                palette: p,
              ),
              _KpiTile(
                label: 'Words',
                value: '${(c.totalWordsRead / 1000).toStringAsFixed(1)}k',
                icon: Icons.text_fields,
                palette: p,
              ),
              _KpiTile(
                label: 'Streak',
                value: '${c.currentStreak}d',
                icon: Icons.local_fire_department,
                palette: p,
              ),
            ],
          ),

          const SizedBox(height: 16),
          // Bar chart for recent 10 days
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Reading Minutes',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 120,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: recent.map((s) {
                        final ratio = s.minutesRead / maxMin;
                        final label = s.dateKey.length >= 10
                            ? s.dateKey.substring(8)
                            : s.dateKey;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: FractionallySizedBox(
                                    heightFactor: ratio.clamp(0.06, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: s.minutesRead > 0
                                            ? p.accent
                                            : p.surfaceElevated,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Achievements',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '$unlocked / ${kAchievementsCatalog.length} unlocked',
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kAchievementsCatalog.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 900 ? 5 : 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (_, i) {
              final a = kAchievementsCatalog[i];
              final val = c.metricValue(a.metric);
              final done = val >= a.targetValue;
              return Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: done ? p.accentSoft : p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: done ? p.accent.withValues(alpha: 0.65) : p.border,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      a.icon,
                      size: 24,
                      color: done ? p.accent : p.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      a.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: done ? p.textPrimary : p.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      done ? 'Unlocked' : '$val/${a.targetValue}',
                      style: TextStyle(
                        color: done ? p.accent : p.textSecondary.withValues(alpha: 0.7),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          if (removed.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Reading History (Removed Titles)',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ...removed.map((n) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: BookCover(novel: n, width: 36, height: 52, borderRadius: 6),
                      title: Text(n.displayTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(n.author),
                      trailing: FilledButton.tonal(
                        onPressed: () => c.restoreNovel(n.id),
                        child: const Text('Restore'),
                      ),
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.palette,
  });

  final String label;
  final String value;
  final IconData icon;
  final ArcPalette palette;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: palette.accent, size: 17),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(color: palette.textSecondary, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardStat extends StatelessWidget {
  const _CardStat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
        Text(label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5)),
      ],
    );
  }
}
