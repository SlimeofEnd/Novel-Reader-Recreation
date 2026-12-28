import 'package:material_ui/material_ui.dart';
import '../models/reader_settings.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class ReaderMiniPlayer extends StatelessWidget {
  const ReaderMiniPlayer({
    super.key,
    required this.controller,
    required this.palette,
    this.onTapOpenListen,
  });

  final AppController controller;
  final ArcPalette palette;
  final VoidCallback? onTapOpenListen;

  @override
  Widget build(BuildContext context) {
    final tts = controller.tts;
    if (tts.currentNovelId == null) return const SizedBox.shrink();

    return Material(
      color: palette.surfaceElevated,
      child: InkWell(
        onTap: onTapOpenListen ?? () => controller.setTab(controller.settings.visibleTabs.contains(NavTabId.listen) ? NavTabId.listen : controller.activeTab),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: palette.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  tts.isPlaying && !tts.isPaused
                      ? Icons.graphic_eq
                      : Icons.headphones,
                  color: palette.accent,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tts.currentNovelTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${tts.currentChapterTitle} · ${tts.rate.toStringAsFixed(2)}×'
                      '${tts.sleepRemaining != null ? ' · Sleep ${tts.formatSleepRemaining()}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  tts.isPlaying && !tts.isPaused
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: palette.accent,
                ),
                onPressed: () => tts.togglePlayPause(),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, color: palette.textSecondary, size: 20),
                onPressed: () => tts.stop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
