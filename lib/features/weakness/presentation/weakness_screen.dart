import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/save_service.dart';
import '../../../shared/models/quiz.dart';
import '../../battle/data/quiz_repository.dart';
import '../../battle/domain/battle_state.dart';
import '../../battle/presentation/widgets/conko_dialog.dart';
import '../../battle/presentation/widgets/screen_flash.dart';

// ─── State ────────────────────────────────────────────────

class WeaknessState {
  final BattlePhase phase;
  final List<Quiz> questions;
  final int currentIndex;
  final int correctCount;
  final int total;
  final int timerSeconds;
  final String message;
  final int? selectedChoiceIndex;

  const WeaknessState({
    required this.phase,
    required this.questions,
    required this.currentIndex,
    required this.correctCount,
    required this.total,
    required this.timerSeconds,
    required this.message,
    this.selectedChoiceIndex,
  });

  bool get isDone => currentIndex >= questions.length;
  Quiz get currentQuestion => questions[currentIndex];

  WeaknessState copyWith({
    BattlePhase? phase,
    List<Quiz>? questions,
    int? currentIndex,
    int? correctCount,
    int? total,
    int? timerSeconds,
    String? message,
    int? selectedChoiceIndex,
  }) =>
      WeaknessState(
        phase: phase ?? this.phase,
        questions: questions ?? this.questions,
        currentIndex: currentIndex ?? this.currentIndex,
        correctCount: correctCount ?? this.correctCount,
        total: total ?? this.total,
        timerSeconds: timerSeconds ?? this.timerSeconds,
        message: message ?? this.message,
        selectedChoiceIndex: selectedChoiceIndex,
      );
}

// ─── Notifier ─────────────────────────────────────────────

final weaknessProvider =
    NotifierProvider<WeaknessNotifier, WeaknessState>(WeaknessNotifier.new);

class WeaknessNotifier extends Notifier<WeaknessState> {
  Timer? _timer;

  @override
  WeaknessState build() {
    ref.onDispose(() => _timer?.cancel());
    return const WeaknessState(
      phase: BattlePhase.ready,
      questions: [],
      currentIndex: 0,
      correctCount: 0,
      total: 0,
      timerSeconds: 30,
      message: '読み込み中...',
    );
  }

  Future<void> init() async {
    final ids = SaveService.loadWrongQuizIds();
    if (ids.isEmpty) {
      state = const WeaknessState(
        phase: BattlePhase.defeat,
        questions: [],
        currentIndex: 0,
        correctCount: 0,
        total: 0,
        timerSeconds: 0,
        message: '間違えた問題がまだありません。',
      );
      return;
    }
    final repo = ref.read(quizRepositoryProvider);
    final quizzes = await repo.loadQuizzesByIds(ids);
    quizzes.shuffle(Random());

    state = WeaknessState(
      phase: BattlePhase.question,
      questions: quizzes,
      currentIndex: 0,
      correctCount: 0,
      total: quizzes.length,
      timerSeconds: GameSettings.timerSeconds,
      message: '苦手問題が${quizzes.length}問あるよ！全問正解を目指そう！',
    );
    _startTimer();
  }

  void answerQuestion(int choiceIndex) {
    if (state.phase != BattlePhase.question) return;
    _timer?.cancel();

    final isCorrect = choiceIndex == state.currentQuestion.correctIndex;
    SaveService.recordQuizResult(
      state.currentQuestion.id,
      state.currentQuestion.chapterIdFromId,
      isCorrect,
    );

    state = state.copyWith(
      phase: isCorrect ? BattlePhase.correct : BattlePhase.incorrect,
      correctCount: isCorrect ? state.correctCount + 1 : state.correctCount,
      selectedChoiceIndex: choiceIndex,
      message: isCorrect ? 'よし！正解！苦手克服に近づいてるよ！' : 'ドンマイ！正解を確認してね！',
    );
  }

  void nextQuestion() {
    final next = state.currentIndex + 1;
    if (next >= state.questions.length) {
      state = state.copyWith(
        phase: BattlePhase.victory,
        currentIndex: next,
        message:
            '全問終了！正解率 ${(state.correctCount / state.total * 100).round()}%',
      );
      return;
    }
    state = state.copyWith(
      phase: BattlePhase.question,
      currentIndex: next,
      timerSeconds: GameSettings.timerSeconds,
      selectedChoiceIndex: null,
      message: '次の問題！（${next + 1}/${state.total}）',
    );
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timerSeconds <= 1) {
        timer.cancel();
        answerQuestion(-1);
      } else {
        state = state.copyWith(timerSeconds: state.timerSeconds - 1);
      }
    });
  }
}

// ─── Screen ───────────────────────────────────────────────

class WeaknessScreen extends ConsumerStatefulWidget {
  const WeaknessScreen({super.key});

  @override
  ConsumerState<WeaknessScreen> createState() => _WeaknessScreenState();
}

class _WeaknessScreenState extends ConsumerState<WeaknessScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(weaknessProvider.notifier).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(weaknessProvider);
    final notifier = ref.read(weaknessProvider.notifier);

    if (state.phase == BattlePhase.ready) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0A1A),
        body: Center(child: CircularProgressIndicator(color: Colors.orange)),
      );
    }

    if (state.phase == BattlePhase.defeat && state.questions.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A1A),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('📚', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                const Text('苦手問題なし！',
                    style: TextStyle(
                        color: Colors.green,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'バトルで問題を解くと\n間違えた問題がここに集まります',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                const SizedBox(height: 32),
                _WeaknessBtn(
                    label: 'ワールドマップへ',
                    color: Colors.white38,
                    onTap: () => context.go('/map')),
              ],
            ),
          ),
        ),
      );
    }

    if (state.phase == BattlePhase.victory) {
      return _WeaknessResultScreen(
        correctCount: state.correctCount,
        total: state.total,
        onRetry: () => notifier.init(),
        onExit: () => context.go('/map'),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _WeaknessHeader(
                  current: state.currentIndex + 1,
                  total: state.total,
                  correct: state.correctCount,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        _WeaknessQuizCard(
                          quiz: state.currentQuestion,
                          timerSeconds: state.timerSeconds,
                          maxTimer: GameSettings.timerSeconds,
                          index: state.currentIndex + 1,
                          total: state.total,
                        ),
                        const SizedBox(height: 8),
                        if (state.phase == BattlePhase.question)
                          _WeaknessChoices(
                            choices: state.currentQuestion.choices,
                            onSelect: (i) => notifier.answerQuestion(i),
                          ),
                        if (state.phase == BattlePhase.correct ||
                            state.phase == BattlePhase.incorrect)
                          _WeaknessExplanation(
                            quiz: state.currentQuestion,
                            isCorrect: state.phase == BattlePhase.correct,
                            onNext: () => notifier.nextQuestion(),
                          ),
                        const SizedBox(height: 8),
                        ConkoDialog(message: state.message),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (state.phase == BattlePhase.correct)
            const ScreenFlash(color: Colors.green),
          if (state.phase == BattlePhase.incorrect)
            const ScreenFlash(color: Colors.red),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────

class _WeaknessHeader extends StatelessWidget {
  final int current;
  final int total;
  final int correct;
  const _WeaknessHeader(
      {required this.current, required this.total, required this.correct});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        border: Border(
            bottom: BorderSide(color: Colors.orange.withOpacity(0.5))),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/map'),
            child: const Text('← 戻る',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          const Spacer(),
          Column(
            children: [
              const Text('弱点克服モード',
                  style: TextStyle(
                      color: Colors.orange, fontSize: 12, letterSpacing: 1)),
              Text('$current / $total 問',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),
          Text('正解: $correct',
              style: const TextStyle(color: Colors.green, fontSize: 12)),
        ],
      ),
    );
  }
}

// ─── Quiz Card ────────────────────────────────────────────

class _WeaknessQuizCard extends StatelessWidget {
  final Quiz quiz;
  final int timerSeconds;
  final int maxTimer;
  final int index;
  final int total;
  const _WeaknessQuizCard({
    required this.quiz,
    required this.timerSeconds,
    required this.maxTimer,
    required this.index,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final timerRatio = maxTimer > 0 ? timerSeconds / maxTimer : 0.0;
    final timerColor = timerRatio > 0.5
        ? Colors.green
        : timerRatio > 0.25
            ? Colors.orange
            : Colors.red;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('問 $index / $total',
                  style: const TextStyle(color: Colors.orange, fontSize: 10)),
              const Spacer(),
              Text('⏱ $timerSeconds 秒',
                  style: TextStyle(
                      color: timerColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: timerRatio.toDouble(),
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(timerColor),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: 10),
          if (quiz.codeSnippet != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(quiz.codeSnippet!,
                  style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 11,
                      fontFamily: 'monospace')),
            ),
            const SizedBox(height: 8),
          ],
          Text(quiz.text,
              style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}

// ─── Choices ──────────────────────────────────────────────

class _WeaknessChoices extends StatelessWidget {
  final List<String> choices;
  final void Function(int) onSelect;
  const _WeaknessChoices({required this.choices, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const labels = ['A', 'B', 'C', 'D'];
    return Column(
      children: List.generate(choices.length, (i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => onSelect(i),
            child: Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.orange.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: Text(labels[i],
                          style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(choices[i],
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─── Explanation ──────────────────────────────────────────

class _WeaknessExplanation extends StatelessWidget {
  final Quiz quiz;
  final bool isCorrect;
  final VoidCallback onNext;
  const _WeaknessExplanation(
      {required this.quiz, required this.isCorrect, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final color = isCorrect ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isCorrect ? '✓ 正解！' : '✗ 不正解',
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('正解: ${quiz.choices[quiz.correctIndex]}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(quiz.explanation,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onNext,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.orange.withOpacity(0.6)),
              ),
              child: const Text('次へ ►',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.orange,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Result ───────────────────────────────────────────────

class _WeaknessResultScreen extends StatelessWidget {
  final int correctCount;
  final int total;
  final VoidCallback onRetry;
  final VoidCallback onExit;
  const _WeaknessResultScreen(
      {required this.correctCount,
      required this.total,
      required this.onRetry,
      required this.onExit});

  @override
  Widget build(BuildContext context) {
    final rate = total > 0 ? (correctCount / total * 100).round() : 0;
    final isGood = rate >= 80;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isGood ? '🎉 弱点克服！' : '📚 もう一度！',
                style: TextStyle(
                    color: isGood ? Colors.green : Colors.orange,
                    fontSize: 24,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text('正答率: $rate%',
                  style: const TextStyle(color: Colors.white, fontSize: 32)),
              Text('$correctCount / $total 問正解',
                  style:
                      const TextStyle(color: Colors.white54, fontSize: 16)),
              const SizedBox(height: 32),
              _WeaknessBtn(label: 'もう一度挑戦', color: Colors.orange, onTap: onRetry),
              const SizedBox(height: 12),
              _WeaknessBtn(
                  label: 'ワールドマップへ',
                  color: Colors.white38,
                  onTap: onExit),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeaknessBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _WeaknessBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.6)),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color == Colors.white38 ? Colors.white54 : color,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
