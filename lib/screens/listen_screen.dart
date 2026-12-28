import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/novel.dart';
import '../models/reader_settings.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/book_cover.dart';

class ListenScreen extends StatelessWidget {
  const ListenScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  void _showAddTermDialog(BuildContext context) {
    final srcCtrl = TextEditingController();
    final repCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Pronunciation Rule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: srcCtrl,
              decoration: const InputDecoration(labelText: 'Word / Name (e.g. Kaelen)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: repCtrl,
              decoration: const InputDecoration(labelText: 'Spoken as (e.g. Kay-len)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              controller.addTermReplacement(srcCtrl.text, repCtrl.text);
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _importTermsTxt(BuildContext context) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final raw = utf8.decode(bytes, allowMalformed: true);
      final count = await controller.importTermsFromTxt(raw);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $count replacement rule${count == 1 ? '' : 's'}.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to import .txt: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = palette;
    final s = c.settings;
    final tts = c.tts;
    final activeNovel = tts.currentNovelId != null
        ? c.findNovel(tts.currentNovelId!)
        : c.continueReadingNovel;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          Text(
            'Listen',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Offline text-to-speech studio, ambience & pronunciation rules',
            style: TextStyle(color: p.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 16),

          // Now playing card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (activeNovel != null)
                        BookCover(
                          novel: activeNovel,
                          width: 78,
                          height: 114,
                          borderRadius: 12,
                        ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tts.isPlaying && !tts.isPaused ? 'PLAYING NOW' : 'READY TO NARRATE',
                              style: TextStyle(
                                color: p.accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activeNovel?.displayTitle ?? 'Pick a book to begin',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tts.currentChapterTitle.isNotEmpty
                                  ? tts.currentChapterTitle
                                  : (activeNovel?.currentChapter?.title ?? ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                            ),
                            if (tts.currentNovelId != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Paragraph ${tts.currentParagraphIndex + 1} · Voice: ${tts.selectedVoice}',
                                style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Previous paragraph',
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: tts.currentNovelId != null ? tts.previousParagraph : null,
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            shape: const CircleBorder(),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: activeNovel == null
                              ? null
                              : () {
                                  if (tts.currentNovelId == null) {
                                    c.playChapterWithTts(
                                      activeNovel,
                                      activeNovel.currentChapterIndex,
                                    );
                                  } else {
                                    tts.togglePlayPause();
                                  }
                                },
                          child: Icon(
                            tts.isPlaying && !tts.isPaused
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      IconButton.outlined(
                        tooltip: 'Next paragraph',
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: tts.currentNovelId != null ? tts.nextParagraph : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Narration Controls',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Voice Profile'),
                      DropdownButton<String>(
                        value: tts.availableVoices.contains(tts.selectedVoice)
                            ? tts.selectedVoice
                            : tts.availableVoices.first,
                        underline: const SizedBox.shrink(),
                        items: tts.availableVoices
                            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            c.updateSettings((cfg) => cfg.ttsVoiceName = v);
                          }
                        },
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Speed'),
                      Text('${s.ttsRate.toStringAsFixed(2)}×',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  Slider(
                    value: s.ttsRate,
                    min: 0.75,
                    max: 2.0,
                    divisions: 10,
                    onChanged: (v) => c.updateSettings((cfg) => cfg.ttsRate = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Pause after paragraph'),
                      Text('${s.ttsParagraphPauseMs} ms',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  Slider(
                    value: s.ttsParagraphPauseMs.toDouble(),
                    min: 100,
                    max: 1500,
                    divisions: 14,
                    onChanged: (v) =>
                        c.updateSettings((cfg) => cfg.ttsParagraphPauseMs = v.round()),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-advance to next chapter'),
                    value: s.ttsAutoAdvance,
                    onChanged: (v) => c.updateSettings((cfg) => cfg.ttsAutoAdvance = v),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          // Sleep timer (up to 12 hours, pauses while narration is paused)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bedtime_outlined, color: p.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Sleep Timer',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        tts.formatSleepRemaining(),
                        style: TextStyle(
                          color: p.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Supports up to 12 hours and pauses automatically while narration is paused.',
                    style: TextStyle(color: p.textSecondary, fontSize: 11.8),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final opt in const [
                        ('Off', null),
                        ('15m', Duration(minutes: 15)),
                        ('30m', Duration(minutes: 30)),
                        ('1h', Duration(hours: 1)),
                        ('3h', Duration(hours: 3)),
                        ('6h', Duration(hours: 6)),
                        ('12h', Duration(hours: 12)),
                      ])
                        ChoiceChip(
                          label: Text(opt.$1),
                          selected: opt.$2 == null
                              ? tts.sleepRemaining == null
                              : (tts.sleepRemaining != null &&
                                  (tts.sleepRemaining!.inMinutes - opt.$2!.inMinutes).abs() < 2),
                          onSelected: (_) => tts.setSleepTimer(opt.$2),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          // Ambient soundscape mixer
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ambient Soundscape',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AmbientSoundType.values.map((type) {
                      final label = switch (type) {
                        AmbientSoundType.none => 'Off',
                        AmbientSoundType.rain => '🌧 Rain',
                        AmbientSoundType.fireplace => '🔥 Fireplace',
                        AmbientSoundType.softPiano => '🎹 Soft Piano',
                      };
                      return ChoiceChip(
                        label: Text(label),
                        selected: s.ambientSound == type,
                        onSelected: (_) =>
                            c.updateSettings((cfg) => cfg.ambientSound = type),
                      );
                    }).toList(),
                  ),
                  if (s.ambientSound != AmbientSoundType.none) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Background volume'),
                        Text('${(s.ambientVolume * 100).round()}%'),
                      ],
                    ),
                    Slider(
                      value: s.ambientVolume,
                      onChanged: (v) => c.updateSettings((cfg) => cfg.ambientVolume = v),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          // Pronunciation / term replacement rules
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Term Replacement',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _importTermsTxt(context),
                        icon: const Icon(Icons.upload_file, size: 16),
                        label: const Text('.txt'),
                      ),
                      IconButton(
                        tooltip: 'Add rule',
                        icon: Icon(Icons.add_circle_outline, color: p.accent),
                        onPressed: () => _showAddTermDialog(context),
                      ),
                    ],
                  ),
                  Text(
                    'Fix character names or terms once for narration (supports word=replacement .txt lists).',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  if (c.termReplacements.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text('No rules yet.', style: TextStyle(color: p.textSecondary)),
                    )
                  else
                    ...c.termReplacements.map((r) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${r.source}  →  ${r.replacement}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => c.removeTermReplacement(r.id),
                          ),
                        )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Text(
            'Queue from Your Shelf',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...c.novels
              .where((n) => !n.isRemoved && n.format != BookFormat.cbz)
              .take(5)
              .map((n) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: BookCover(novel: n, width: 38, height: 54, borderRadius: 6),
                        title: Text(n.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(n.currentChapter?.title ?? 'Chapter 1',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(
                          icon: Icon(Icons.play_arrow_rounded, color: p.accent),
                          onPressed: () => c.playChapterWithTts(n, n.currentChapterIndex),
                        ),
                      ),
                    ),
                  )),
        ],
      ),
    );
  }
}
