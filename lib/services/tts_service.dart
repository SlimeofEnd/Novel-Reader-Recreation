import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/study_models.dart';

class ArcTtsService extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _engineAvailable = true;

  bool isPlaying = false;
  bool isPaused = false;
  String? currentNovelId;
  String currentNovelTitle = '';
  int currentChapterIndex = 0;
  String currentChapterTitle = '';
  int currentParagraphIndex = 0;
  List<String> _paragraphs = [];
  List<TermReplacement> _replacements = [];

  double rate = 1.0;
  double pitch = 1.0;
  String selectedVoice = 'System Default';
  int paragraphPauseMs = 350;
  bool autoAdvance = true;

  // Sleep timer (up to 12h), pauses countdown while narration is paused
  Duration? sleepRemaining;
  Timer? _sleepTimer;
  Timer? _fallbackTimer;
  VoidCallback? onChapterFinished;

  List<String> availableVoices = const [
    'System Default',
    'Warm Narrator (EN)',
    'Calm Alto (EN)',
    'Crisp Reader (ES)',
    'Soft Voice (ZH)',
    'Deep Baritone (EN)',
  ];

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _tts.setSpeechRate(kIsWeb ? rate : (rate * 0.5).clamp(0.25, 1.0));
      await _tts.setPitch(pitch);
      _tts.setCompletionHandler(() {
        if (!isPlaying || isPaused) return;
        _advanceParagraphAfterPause();
      });
      _tts.setErrorHandler((_) {
        _engineAvailable = false;
      });
      final voices = await _tts.getVoices;
      if (voices is List && voices.isNotEmpty) {
        final names = <String>{'System Default'};
        for (final v in voices.take(24)) {
          if (v is Map && v['name'] != null) {
            names.add(v['name'].toString());
          }
        }
        availableVoices = names.toList();
      }
    } catch (_) {
      _engineAvailable = false;
    }
  }

  String applyReplacements(String text) {
    var result = text;
    for (final rule in _replacements) {
      result = rule.apply(result);
    }
    return result;
  }

  void updateConfig({
    double? newRate,
    double? newPitch,
    String? voice,
    int? pauseMs,
    bool? shouldAutoAdvance,
    List<TermReplacement>? replacements,
  }) {
    if (newRate != null) rate = newRate;
    if (newPitch != null) pitch = newPitch;
    if (voice != null) selectedVoice = voice;
    if (pauseMs != null) paragraphPauseMs = pauseMs;
    if (shouldAutoAdvance != null) autoAdvance = shouldAutoAdvance;
    if (replacements != null) _replacements = replacements;
    if (_initialized && _engineAvailable) {
      _tts.setSpeechRate(kIsWeb ? rate : (rate * 0.5).clamp(0.25, 1.0)).catchError((_) {});
      _tts.setPitch(pitch).catchError((_) {});
    }
    notifyListeners();
  }

  Future<void> startReading({
    required String novelId,
    required String novelTitle,
    required int chapterIndex,
    required String chapterTitle,
    required List<String> paragraphs,
    int startParagraph = 0,
    List<TermReplacement> replacements = const [],
  }) async {
    await _ensureInit();
    _fallbackTimer?.cancel();

    currentNovelId = novelId;
    currentNovelTitle = novelTitle;
    currentChapterIndex = chapterIndex;
    currentChapterTitle = chapterTitle;
    _paragraphs = paragraphs;
    _replacements = replacements;
    currentParagraphIndex =
        paragraphs.isEmpty ? 0 : startParagraph.clamp(0, paragraphs.length - 1);
    isPlaying = true;
    isPaused = false;
    notifyListeners();

    if (paragraphs.isEmpty) {
      stop();
      return;
    }
    await _speakCurrentParagraph();
  }

  Future<void> _speakCurrentParagraph() async {
    if (!isPlaying || isPaused) return;
    if (currentParagraphIndex >= _paragraphs.length) {
      isPlaying = false;
      notifyListeners();
      if (autoAdvance) {
        onChapterFinished?.call();
      }
      return;
    }

    final raw = _paragraphs[currentParagraphIndex];
    final spoken = applyReplacements(raw);

    if (_engineAvailable) {
      try {
        await _tts.speak(spoken);
        return;
      } catch (_) {
        _engineAvailable = false;
      }
    }

    // Graceful cadence timer fallback when native TTS engine is absent (e.g. headless test/sandbox)
    final words = spoken.split(RegExp(r'\s+')).length;
    final ms = ((words / (2.7 * rate)) * 1000).clamp(1800, 14000).round();
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(Duration(milliseconds: ms), () {
      if (isPlaying && !isPaused) {
        _advanceParagraphAfterPause();
      }
    });
  }

  void _advanceParagraphAfterPause() {
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(Duration(milliseconds: paragraphPauseMs), () {
      if (!isPlaying || isPaused) return;
      currentParagraphIndex++;
      notifyListeners();
      _speakCurrentParagraph();
    });
  }

  Future<void> togglePlayPause() async {
    if (currentNovelId == null) return;
    if (isPlaying && !isPaused) {
      isPaused = true;
      _fallbackTimer?.cancel();
      if (_engineAvailable) {
        try {
          await _tts.stop();
        } catch (_) {}
      }
      notifyListeners();
    } else {
      isPlaying = true;
      isPaused = false;
      notifyListeners();
      await _speakCurrentParagraph();
    }
  }

  Future<void> nextParagraph() async {
    if (_paragraphs.isEmpty) return;
    _fallbackTimer?.cancel();
    if (_engineAvailable) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
    if (currentParagraphIndex + 1 < _paragraphs.length) {
      currentParagraphIndex++;
      notifyListeners();
      if (isPlaying && !isPaused) await _speakCurrentParagraph();
    } else if (autoAdvance) {
      onChapterFinished?.call();
    }
  }

  Future<void> previousParagraph() async {
    if (_paragraphs.isEmpty) return;
    _fallbackTimer?.cancel();
    if (_engineAvailable) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
    currentParagraphIndex = (currentParagraphIndex - 1).clamp(0, _paragraphs.length - 1);
    notifyListeners();
    if (isPlaying && !isPaused) await _speakCurrentParagraph();
  }

  Future<void> stop() async {
    _fallbackTimer?.cancel();
    isPlaying = false;
    isPaused = false;
    if (_engineAvailable) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
    notifyListeners();
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null) {
      sleepRemaining = null;
      notifyListeners();
      return;
    }
    // Cap at 12 hours just like Arc Reader
    final capped = duration > const Duration(hours: 12)
        ? const Duration(hours: 12)
        : duration;
    sleepRemaining = capped;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (sleepRemaining == null) {
        timer.cancel();
        return;
      }
      // Pause countdown while narration is paused
      if (!isPlaying || isPaused) return;

      final next = sleepRemaining! - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        sleepRemaining = null;
        timer.cancel();
        stop();
      } else {
        sleepRemaining = next;
        notifyListeners();
      }
    });
  }

  String formatSleepRemaining() {
    if (sleepRemaining == null) return 'Off';
    final d = sleepRemaining!;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }
}
