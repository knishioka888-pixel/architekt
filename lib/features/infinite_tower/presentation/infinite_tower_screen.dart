import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/save_service.dart';
import '../../../shared/models/quiz.dart';
import '../../battle/data/quiz_repository.dart';
import '../../battle/domain/battle_state.dart';
import '../../battle/presentation/widgets/conko_dialog.dart';
import '../../battle/presentation/widgets/enemy_sprite.dart';
import '../../battle/presentation/widgets/hp_bar.dart';
import '../../battle/presentation/widgets/screen_flash.dart';

// ─── State ────────────────────────────────────────────────

class TowerBattleState {
  final int floor;
  final BattlePhase phase;
  final List<Quiz> questions;
  final int currentQuestionIndex;
  final String enemyName;
  final String enemyEmoji;
  final int enemyHp;
  final int enemyMaxHp;
  final int playerHp;
  final int playerMaxHp;
  final int timerSeconds;
  final int comboCount;
  final int maxCombo;
  final int totalCorrect;
  final int totalWrong;
  final String conkoMessage;
  final int? selectedChoiceIndex;
  final Set<int> wrongQuestionIndices;
  final Set<String> solvedQuestionIds;
  final List<Quiz> originalQuestions;

  const TowerBattleState({
    required this.floor,
    required this.phase,
    required this.questions,
    required this.currentQuestionIndex,
    required this.enemyName,
    required this.enemyEmoji,
    required this.enemyHp,
    required this.enemyMaxHp,
    required this.playerHp,
    required this.playerMaxHp,
    required this.timerSeconds,
    required this.comboCount,
    required this.maxCombo,
    required this.totalCorrect,
    required this.totalWrong,
    required this.conkoMessage,
    this.selectedChoiceIndex,
    this.wrongQuestionIndices = const {},
    this.solvedQuestionIds = const {},
    this.originalQuestions = const [],
  });

  bool get isLastQuestion => currentQuestionIndex >= questions.length - 1;
  Quiz get currentQuestion => questions[currentQuestionIndex];
  double get playerHpRatio => playerMaxHp > 0 ? playerHp / playerMaxHp : 0;
  double get enemyHpRatio => enemyMaxHp > 0 ? enemyHp / enemyMaxHp : 0;

  TowerBattleState copyWith({
    int? floor,
    BattlePhase? phase,
    List<Quiz>? questions,
    int? currentQuestionIndex,
    String? enemyName,
    String? enemyEmoji,
    int? enemyHp,
    int? enemyMaxHp,
    int? playerHp,
    int? playerMaxHp,
    int? timerSeconds,
    int? comboCount,
    int? maxCombo,
    int? totalCorrect,
    int? totalWrong,
    String? conkoMessage,
    int? selectedChoiceIndex,
    Set<int>? wrongQuestionIndices,
    Set<String>? solvedQuestionIds,
    List<Quiz>? originalQuestions,
  }) =>
      TowerBattleState(
        floor: floor ?? this.floor,
        phase: phase ?? this.phase,
        questions: questions ?? this.questions,
        currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
        enemyName: enemyName ?? this.enemyName,
        enemyEmoji: enemyEmoji ?? this.enemyEmoji,
        enemyHp: enemyHp ?? this.enemyHp,
        enemyMaxHp: enemyMaxHp ?? this.enemyMaxHp,
        playerHp: playerHp ?? this.playerHp,
        playerMaxHp: playerMaxHp ?? this.playerMaxHp,
        timerSeconds: timerSeconds ?? this.timerSeconds,
        comboCount: comboCount ?? this.comboCount,
        maxCombo: maxCombo ?? this.maxCombo,
        totalCorrect: totalCorrect ?? this.totalCorrect,
        totalWrong: totalWrong ?? this.totalWrong,
        conkoMessage: conkoMessage ?? this.conkoMessage,
        selectedChoiceIndex: selectedChoiceIndex,
        wrongQuestionIndices: wrongQuestionIndices ?? this.wrongQuestionIndices,
        solvedQuestionIds: solvedQuestionIds ?? this.solvedQuestionIds,
        originalQuestions: originalQuestions ?? this.originalQuestions,
      );
}

// ─── Notifier ─────────────────────────────────────────────

final towerProvider =
    NotifierProvider<TowerNotifier, TowerBattleState>(TowerNotifier.new);

class TowerNotifier extends Notifier<TowerBattleState> {
  Timer? _timer;
  List<Quiz> _allQuestions = [];
  List<Quiz> _towerQuestions = [];
  final _rng = Random();

  static const _playerMaxHp = AppConstants.playerMaxHp;
  static const _questionsPerFloor = 5;

  @override
  TowerBattleState build() {
    ref.onDispose(() => _timer?.cancel());
    return TowerBattleState(
      floor: 1,
      phase: BattlePhase.ready,
      questions: const [],
      currentQuestionIndex: 0,
      enemyName: '...',
      enemyEmoji: '👾',
      enemyHp: 100,
      enemyMaxHp: 100,
      playerHp: _playerMaxHp,
      playerMaxHp: _playerMaxHp,
      timerSeconds: GameSettings.timerSeconds,
      comboCount: 0,
      maxCombo: 0,
      totalCorrect: 0,
      totalWrong: 0,
      conkoMessage: '読み込み中...',
    );
  }

  Future<void> init() async {
    final repo = ref.read(quizRepositoryProvider);
    _allQuestions = await repo.loadAllQuestions();
    _towerQuestions = await repo.loadTowerQuestions();
    await _startFloor(1, _playerMaxHp);
  }

  Future<void> _startFloor(int floor, int currentHp) async {
    _timer?.cancel();
    final questions = _selectQuestions(floor);
    final enemyData = _enemyForFloor(floor);
    final enemyHp = floor * 10;
    final restoredHp = (currentHp + 5).clamp(0, _playerMaxHp);

    state = TowerBattleState(
      floor: floor,
      phase: BattlePhase.question,
      questions: questions,
      currentQuestionIndex: 0,
      enemyName: enemyData.$1,
      enemyEmoji: enemyData.$2,
      enemyHp: enemyHp,
      enemyMaxHp: enemyHp,
      playerHp: restoredHp,
      playerMaxHp: _playerMaxHp,
      timerSeconds: GameSettings.timerSeconds,
      comboCount: 0,
      maxCombo: 0,
      totalCorrect: 0,
      totalWrong: 0,
      conkoMessage: floor % 10 == 0
          ? '⚠️ ${floor}階！ボスが待ってるよ！'
          : '${floor}階に突入！',
      originalQuestions: questions,
    );
    _startTimer();
  }

  List<Quiz> _selectQuestions(int floor) {
    final pool = <Quiz>[];
    if (floor <= 10) {
      pool.addAll(_allQuestions.where((q) => q.chapterIdFromId <= 4));
    } else if (floor <= 20) {
      pool.addAll(_allQuestions.where((q) => q.chapterIdFromId <= 9));
    } else if (floor <= 30) {
      pool.addAll(_allQuestions.where((q) => q.chapterIdFromId <= 14));
    } else {
      pool.addAll(_allQuestions);
      pool.addAll(_towerQuestions);
    }
    if (pool.isEmpty) pool.addAll(_allQuestions);
    pool.shuffle(_rng);
    return pool.take(_questionsPerFloor).toList();
  }

  (String, String) _enemyForFloor(int floor) {
    if (floor % 10 == 0) {
      final bosses = [
        ('設計汚染のアーキデーモン', '👹'),
        ('命令型の古代神', '🔱'),
        ('競合条件の混沌体', '⚡'),
        ('腐敗コードの魔王', '🧟'),
        ('真・大バグ神 NULLUS-Ω', '💀'),
      ];
      return bosses[((floor ~/ 10) - 1) % bosses.length];
    }
    final normals = [
      ('起動不能の廃端末', '🖥️'), ('型狂いのグリッチ', '🎃'),
      ('計算狂いのカリキュレータ', '🔢'), ('無限ループの双子', '🔄'),
      ('無限増殖バグ', '🦠'), ('境界越えの大蛇', '🐍'),
      ('スコープの幽霊', '👻'), ('裸のデータ群', '💾'),
      ('コピーペーストの怪物', '📋'), ('未完成の傀儡', '🤖'),
    ];
    return normals[floor % normals.length];
  }

  void answerQuestion(int choiceIndex) {
    if (state.phase != BattlePhase.question) return;
    _timer?.cancel();

    final isCorrect = choiceIndex == state.currentQuestion.correctIndex;
    final isCritical = state.timerSeconds >= AppConstants.criticalTimerThreshold;

    SaveService.recordQuizResult(
      state.currentQuestion.id,
      state.currentQuestion.chapterIdFromId,
      isCorrect,
    );

    if (isCorrect) {
      final damage = isCritical
          ? (AppConstants.correctDamage * AppConstants.criticalMultiplier).toInt()
          : AppConstants.correctDamage;
      final newEnemyHp = (state.enemyHp - damage).clamp(0, state.enemyMaxHp);
      final newCombo = state.comboCount + 1;
      state = state.copyWith(
        phase: BattlePhase.correct,
        enemyHp: newEnemyHp,
        comboCount: newCombo,
        maxCombo: newCombo > state.maxCombo ? newCombo : state.maxCombo,
        totalCorrect: state.totalCorrect + 1,
        solvedQuestionIds: {...state.solvedQuestionIds, state.currentQuestion.id},
        selectedChoiceIndex: choiceIndex,
        conkoMessage: newCombo >= AppConstants.comboThreshold
            ? '$newCombo連続！コンボボーナス！'
            : 'よし！正解！',
      );
    } else {
      final newPlayerHp =
          (state.playerHp - AppConstants.incorrectDamage).clamp(0, state.playerMaxHp);
      state = state.copyWith(
        phase: BattlePhase.incorrect,
        playerHp: newPlayerHp,
        comboCount: 0,
        totalWrong: state.totalWrong + 1,
        selectedChoiceIndex: choiceIndex,
        wrongQuestionIndices: {...state.wrongQuestionIndices, state.currentQuestionIndex},
        conkoMessage: 'ドンマイ！覚えておいて！',
      );
    }
  }

  void nextQuestion() {
    if (state.enemyHp <= 0) {
      SaveService.saveTowerBestFloor(state.floor);
      state = state.copyWith(
        phase: BattlePhase.victory,
        conkoMessage: '${state.floor}階クリア！次の階へ！',
      );
      return;
    }
    if (state.playerHp <= 0) {
      SaveService.saveTowerBestFloor(state.floor);
      state = state.copyWith(
        phase: BattlePhase.defeat,
        conkoMessage: 'バグに飲み込まれた…${state.floor}階で力尽きた…',
      );
      return;
    }
    if (state.isLastQuestion) {
      final wrongIndices = state.wrongQuestionIndices;
      if (wrongIndices.isEmpty) {
        SaveService.saveTowerBestFloor(state.floor);
        state = state.copyWith(
          phase: BattlePhase.victory,
          conkoMessage: '全問正解！${state.floor}階クリア！',
        );
        return;
      }
      final wrongQuestions = wrongIndices.map((i) => state.questions[i]).toList();
      state = state.copyWith(
        phase: BattlePhase.question,
        questions: wrongQuestions,
        currentQuestionIndex: 0,
        wrongQuestionIndices: {},
        timerSeconds: GameSettings.timerSeconds,
        selectedChoiceIndex: null,
        conkoMessage: '間違えた問題をもう一度！',
      );
      _startTimer();
      return;
    }
    state = state.copyWith(
      phase: BattlePhase.question,
      currentQuestionIndex: state.currentQuestionIndex + 1,
      timerSeconds: GameSettings.timerSeconds,
      selectedChoiceIndex: null,
      conkoMessage: state.playerHpRatio < 0.3 ? '大丈夫？焦らなくていいよ' : '次の問題だよ！',
    );
    _startTimer();
  }

  Future<void> goNextFloor() async {
    await _startFloor(state.floor + 1, state.playerHp);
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

class InfiniteTowerScreen extends ConsumerStatefulWidget {
  const InfiniteTowerScreen({super.key});

  @override
  ConsumerState<InfiniteTowerScreen> createState() => _InfiniteTowerScreenState();
}

class _InfiniteTowerScreenState extends ConsumerState<InfiniteTowerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(towerProvider.notifier).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(towerProvider);
    final notifier = ref.read(towerProvider.notifier);

    if (state.phase == BattlePhase.ready) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0A1A),
        body: Center(child: CircularProgressIndicator(color: Colors.purple)),
      );
    }
    if (state.phase == BattlePhase.victory) {
      return _FloorClearScreen(
        floor: state.floor,
        onNext: () => notifier.goNextFloor(),
        onExit: () => context.go('/map'),
      );
    }
    if (state.phase == BattlePhase.defeat) {
      return _GameOverScreen(
        floor: state.floor,
        bestFloor: SaveService.loadTowerBestFloor(),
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
                _TowerHeader(state: state),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        EnemySprite(
                          phase: state.phase,
                          enemyHp: state.enemyHp,
                          enemyMaxHp: state.enemyMaxHp,
                          enemyEmoji: state.enemyEmoji,
                          chapterId: state.floor % 20,
                          scale: 0.9,
                        ),
                        const SizedBox(height: 4),
                        HpBar(
                          current: state.enemyHp,
                          max: state.enemyMaxHp,
                          color: AppColors.hpRed,
                        ),
                        const SizedBox(height: 4),
                        Text(state.enemyName,
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 11)),
                        const SizedBox(height: 12),
                        _TowerQuizCard(
                          quiz: state.currentQuestion,
                          timerSeconds: state.timerSeconds,
                          maxTimer: GameSettings.timerSeconds,
                          index: state.currentQuestionIndex + 1,
                          total: state.questions.length,
                        ),
                        const SizedBox(height: 8),
                        if (state.phase == BattlePhase.question)
                          _TowerChoices(
                            choices: state.currentQuestion.choices,
                            onSelect: (i) => notifier.answerQuestion(i),
                          ),
                        if (state.phase == BattlePhase.correct ||
                            state.phase == BattlePhase.incorrect)
                          _TowerExplanation(
                            quiz: state.currentQuestion,
                            isCorrect: state.phase == BattlePhase.correct,
                            selectedIndex: state.selectedChoiceIndex,
                            onNext: () => notifier.nextQuestion(),
                          ),
                        const SizedBox(height: 8),
                        HpBar(
                          current: state.playerHp,
                          max: state.playerMaxHp,
                          color: AppColors.hpGreen,
                        ),
                        const SizedBox(height: 4),
                        ConkoDialog(message: state.conkoMessage),
                        const SizedBox(height: 16),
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

// ─── Tower Quiz Card ──────────────────────────────────────

class _TowerQuizCard extends StatelessWidget {
  final Quiz quiz;
  final int timerSeconds;
  final int maxTimer;
  final int index;
  final int total;
  const _TowerQuizCard({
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
        border: Border.all(color: Colors.purple.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('問 $index / $total',
                  style: const TextStyle(color: Colors.purple, fontSize: 10)),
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
              child: Text(
                quiz.codeSnippet!,
                style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 11,
                    fontFamily: 'monospace'),
              ),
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

// ─── Tower Choices ────────────────────────────────────────

class _TowerChoices extends StatelessWidget {
  final List<String> choices;
  final void Function(int) onSelect;
  const _TowerChoices({required this.choices, required this.onSelect});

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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.purple.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: Text(labels[i],
                          style: const TextStyle(
                              color: Colors.purple,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(choices[i],
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13)),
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

// ─── Tower Explanation ────────────────────────────────────

class _TowerExplanation extends StatelessWidget {
  final Quiz quiz;
  final bool isCorrect;
  final int? selectedIndex;
  final VoidCallback onNext;
  const _TowerExplanation({
    required this.quiz,
    required this.isCorrect,
    required this.selectedIndex,
    required this.onNext,
  });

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
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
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
                color: Colors.purple.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.purple.withOpacity(0.6)),
              ),
              child: const Text('次へ ►',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.purple,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────

class _TowerHeader extends StatelessWidget {
  final TowerBattleState state;
  const _TowerHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final isBossFloor = state.floor % 10 == 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        border: Border(
          bottom: BorderSide(
            color: isBossFloor
                ? Colors.red.withOpacity(0.7)
                : Colors.purple.withOpacity(0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/map'),
            child: const Text('← 撤退',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          const Spacer(),
          Column(
            children: [
              Text(
                isBossFloor ? '⚠️ BOSS FLOOR ⚠️' : '無限塔',
                style: TextStyle(
                  color: isBossFloor ? Colors.red : Colors.purple,
                  fontSize: 10,
                  letterSpacing: 2,
                ),
              ),
              Text(
                '${state.floor} 階',
                style: TextStyle(
                  color: isBossFloor ? Colors.red : Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('BEST: ${SaveService.loadTowerBestFloor()}階',
                  style: const TextStyle(color: Colors.white38, fontSize: 10)),
              Text('正解: ${state.totalCorrect}  ミス: ${state.totalWrong}',
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Floor Clear ──────────────────────────────────────────

class _FloorClearScreen extends StatelessWidget {
  final int floor;
  final VoidCallback onNext;
  final VoidCallback onExit;
  const _FloorClearScreen(
      {required this.floor, required this.onNext, required this.onExit});

  String _titleFor(int f) {
    if (f >= 50) return '塔の覇者';
    if (f >= 30) return '深淵の探索者';
    if (f >= 20) return '中堅の登山家';
    if (f >= 10) return '見習い登山家';
    return '初心者冒険者';
  }

  @override
  Widget build(BuildContext context) {
    final isBoss = floor % 10 == 0;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isBoss ? '⚠️ BOSS CLEAR ⚠️' : 'FLOOR CLEAR',
                style: TextStyle(
                    color: isBoss ? Colors.red : Colors.purple,
                    fontSize: 14,
                    letterSpacing: 3),
              ),
              const SizedBox(height: 12),
              Text('$floor 階',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('称号：${_titleFor(floor)}',
                  style: const TextStyle(color: Colors.amber, fontSize: 16)),
              const SizedBox(height: 32),
              _TowerBtn(label: '${floor + 1}階へ進む', color: Colors.purple, onTap: onNext),
              const SizedBox(height: 12),
              _TowerBtn(label: 'ワールドマップへ戻る', color: Colors.white38, onTap: onExit),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Game Over ────────────────────────────────────────────

class _GameOverScreen extends StatelessWidget {
  final int floor;
  final int bestFloor;
  final VoidCallback onRetry;
  final VoidCallback onExit;
  const _GameOverScreen(
      {required this.floor, required this.bestFloor, required this.onRetry, required this.onExit});

  @override
  Widget build(BuildContext context) {
    final isNewRecord = floor >= bestFloor;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('GAME OVER',
                  style: TextStyle(
                      color: Colors.red,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4)),
              const SizedBox(height: 16),
              Text('到達階数：$floor 階',
                  style: const TextStyle(color: Colors.white, fontSize: 20)),
              const SizedBox(height: 8),
              if (isNewRecord)
                const Text('🎉 NEW RECORD!',
                    style: TextStyle(color: Colors.amber, fontSize: 16))
              else
                Text('ベスト：$bestFloor 階',
                    style: const TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 32),
              _TowerBtn(label: '最初からやり直す', color: Colors.red, onTap: onRetry),
              const SizedBox(height: 12),
              _TowerBtn(label: 'ワールドマップへ戻る', color: Colors.white38, onTap: onExit),
            ],
          ),
        ),
      ),
    );
  }
}

class _TowerBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _TowerBtn({required this.label, required this.color, required this.onTap});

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
