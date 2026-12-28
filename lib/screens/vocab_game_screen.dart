import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class VocabGameScreen extends StatefulWidget {
  const VocabGameScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  final AppController controller;
  final ArcPalette palette;

  @override
  State<VocabGameScreen> createState() => _VocabGameScreenState();
}

class _VocabGameScreenState extends State<VocabGameScreen> {
  bool _quizMode = false;
  int _quizIndex = 0;
  int _score = 0;
  String? _feedback;
  final _rng = Random();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final p = ArcPalette.fromSettings(c.settings);
        final words = c.vocab;

        return Scaffold(
          backgroundColor: p.background,
          appBar: AppBar(
            title: const Text('Vocabulary Studio'),
            actions: [
              if (words.length >= 2)
                TextButton.icon(
                  onPressed: () => setState(() {
                    _quizMode = !_quizMode;
                    _quizIndex = 0;
                    _score = 0;
                    _feedback = null;
                  }),
                  icon: Icon(_quizMode ? Icons.list : Icons.quiz_outlined),
                  label: Text(_quizMode ? 'List' : 'Play Quiz'),
                ),
            ],
          ),
          body: words.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      'Tap any word while reading to define it and save it here for review.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                )
              : _quizMode
                  ? _buildQuiz(c, p)
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: words.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final w = words[i];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      w.word,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      w.partOfSpeech,
                                      style: TextStyle(
                                        color: p.accent,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Mastery ${w.masteryLevel}/3',
                                      style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.delete_outline, size: 18),
                                      onPressed: () => c.removeVocabWord(w.id),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(w.definition,
                                    style: TextStyle(color: p.textPrimary, fontSize: 13.5)),
                                if (w.contextSentence.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '"${w.contextSentence}"',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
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

  Widget _buildQuiz(AppController c, ArcPalette p) {
    final words = c.vocab;
    if (_quizIndex >= words.length) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(28),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, color: p.accent, size: 46),
                const SizedBox(height: 12),
                Text(
                  'Quiz Complete!',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You scored $_score out of ${words.length}.',
                  style: TextStyle(color: p.textSecondary),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => setState(() {
                    _quizIndex = 0;
                    _score = 0;
                    _feedback = null;
                  }),
                  child: const Text('Play Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final target = words[_quizIndex];
    final choices = <String>[target.word];
    final pool = words.where((w) => w.id != target.id).toList()..shuffle(_rng);
    for (final other in pool.take(3)) {
      choices.add(other.word);
    }
    choices.sort();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: (_quizIndex + 1) / words.length,
            backgroundColor: p.surfaceElevated,
            valueColor: AlwaysStoppedAnimation(p.accent),
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Text(
                    'WHICH WORD MATCHES?',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    target.definition,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 18,
                      fontFamily: 'Georgia',
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...choices.map((word) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _feedback != null
                        ? null
                        : () {
                            final correct = word == target.word;
                            c.bumpVocabMastery(target.id, correct);
                            setState(() {
                              if (correct) _score++;
                              _feedback = correct
                                  ? 'Correct! "${target.word}"'
                                  : 'Answer: "${target.word}"';
                            });
                          },
                    child: Text(word,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              )),
          if (_feedback != null) ...[
            const SizedBox(height: 12),
            Text(
              _feedback!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.accent,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() {
                _quizIndex++;
                _feedback = null;
              }),
              child: const Text('Next Word'),
            ),
          ],
        ],
      ),
    );
  }
}
