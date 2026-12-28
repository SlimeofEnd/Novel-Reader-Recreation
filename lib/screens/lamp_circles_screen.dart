import 'package:material_ui/material_ui.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class LampCirclesScreen extends StatefulWidget {
  const LampCirclesScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  @override
  State<LampCirclesScreen> createState() => _LampCirclesScreenState();
}

class _LampCirclesScreenState extends State<LampCirclesScreen> {
  final Set<String> _revealedSpoilers = {};

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final p = ArcPalette.fromSettings(c.settings);

        return Scaffold(
          backgroundColor: p.background,
          appBar: AppBar(title: const Text('Reading Circles')),
          body: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: c.circles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) {
              final circle = c.circles[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(circle.emblem, style: const TextStyle(fontSize: 22)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  circle.name,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${circle.bookTitle} · ${circle.memberCount} readers',
                                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => c.toggleJoinCircle(circle.id),
                            child: Text(circle.joined ? 'Joined' : 'Join'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Milestone: Chapter ${circle.milestoneChapter}  ·  Your pace: Chapter ${circle.myChapter}',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...circle.notes.map((n) {
                        final isAhead = n.chapterNumber > circle.myChapter;
                        final revealed = _revealedSpoilers.contains(n.id);
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${n.author} · Ch ${n.chapterNumber}',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (isAhead && !revealed) ...[
                                    const Spacer(),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () =>
                                          setState(() => _revealedSpoilers.add(n.id)),
                                      child: const Text('Reveal spoiler', style: TextStyle(fontSize: 11.5)),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                (isAhead && !revealed)
                                    ? 'Folded to avoid spoilers past Chapter ${circle.myChapter}.'
                                    : n.text,
                                style: TextStyle(
                                  color: (isAhead && !revealed)
                                      ? p.textSecondary
                                      : p.textPrimary,
                                  fontStyle: (isAhead && !revealed)
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          icon: const Icon(Icons.add_comment_outlined, size: 16),
                          label: const Text('Leave note'),
                          onPressed: () {
                            final ctrl = TextEditingController();
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: Text('Note on Ch ${circle.myChapter}'),
                                content: TextField(
                                  controller: ctrl,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    hintText: 'Share a spoiler-free thought…',
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () {
                                      c.addCircleNote(circle.id, circle.myChapter, ctrl.text);
                                      Navigator.pop(context);
                                    },
                                    child: const Text('Post'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
