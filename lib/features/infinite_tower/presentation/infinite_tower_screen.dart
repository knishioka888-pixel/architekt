import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/save_service.dart';
import '../../../shared/models/quiz.dart';
import '../../battle/data/quiz_repository.dart';
import '../../battle/domain/battle_state.dart';
import '../../battle/presentation/widgets/conko_dialog.dart';
import '../../battle/presentation/widgets/enemy_sprite.dart';
import '../../battle/presentation/widgets/hp_bar.dart';
import '../../battle/presentation/widgets/screen_flash.dart';
import '../../battle/presentation/widgets/sort_panel.dart';
import '../../../shared/widgets/pressable.dart';
import '../../../shared/widgets/tower_records_card.dart';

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
  final int runMaxCombo;
  final bool runNoMiss;
  final bool isNewFloorRecord;
  final bool isNewComboRecord;
  final bool isNewNoMissRecord;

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
    this.runMaxCombo = 0,
    this.runNoMiss = true,
    this.isNewFloorRecord = false,
    this.isNewComboRecord = false,
    this.isNewNoMissRecord = false,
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
    int? runMaxCombo,
    bool? runNoMiss,
    bool? isNewFloorRecord,
    bool? isNewComboRecord,
    bool? isNewNoMissRecord,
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
        runMaxCombo: runMaxCombo ?? this.runMaxCombo,
        runNoMiss: runNoMiss ?? this.runNoMiss,
        isNewFloorRecord: isNewFloorRecord ?? this.isNewFloorRecord,
        isNewComboRecord: isNewComboRecord ?? this.isNewComboRecord,
        isNewNoMissRecord: isNewNoMissRecord ?? this.isNewNoMissRecord,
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
    await SaveService.incrementTowerTotalRuns();
    await _startFloor(1, _playerMaxHp);
  }

  Future<void> _startFloor(
    int floor,
    int currentHp, {
    int runMaxCombo = 0,
    bool runNoMiss = true,
  }) async {
    _timer?.cancel();
    AudioService.instance.playBgm(_bgmForFloor(floor));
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
      runMaxCombo: runMaxCombo,
      runNoMiss: runNoMiss,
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

  /// フロア帯ごとにバトルBGMを切り替える（1-10/11-20/21階〜）
  String _bgmForFloor(int floor) {
    if (floor > 20) return AppAssets.bgmBattle3;
    if (floor > 10) return AppAssets.bgmBattle2;
    return AppAssets.bgmBattle;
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

  void answerSort(List<int> userOrder) {
    if (state.phase != BattlePhase.question) return;
    _timer?.cancel();

    final correct = state.currentQuestion.correctOrder;
    if (correct == null) return;

    final isCorrect = _listsEqual(userOrder, correct);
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
      AudioService.instance.playSe(
        newCombo >= AppConstants.comboThreshold
            ? AppAssets.seCombo
            : AppAssets.seCorrect,
      );
      state = state.copyWith(
        phase: BattlePhase.correct,
        enemyHp: newEnemyHp,
        comboCount: newCombo,
        maxCombo: newCombo > state.maxCombo ? newCombo : state.maxCombo,
        runMaxCombo: newCombo > state.runMaxCombo ? newCombo : state.runMaxCombo,
        totalCorrect: state.totalCorrect + 1,
        solvedQuestionIds: {...state.solvedQuestionIds, state.currentQuestion.id},
        conkoMessage: newCombo >= AppConstants.comboThreshold
            ? '$newCombo連続！コンボボーナス！'
            : 'よし！並び順も完璧！',
      );
    } else {
      final newPlayerHp =
          (state.playerHp - AppConstants.incorrectDamage).clamp(0, state.playerMaxHp);
      AudioService.instance.playSe(AppAssets.seIncorrect);
      state = state.copyWith(
        phase: BattlePhase.incorrect,
        playerHp: newPlayerHp,
        comboCount: 0,
        totalWrong: state.totalWrong + 1,
        runNoMiss: false,
        wrongQuestionIndices: {...state.wrongQuestionIndices, state.currentQuestionIndex},
        conkoMessage: 'ドンマイ！正しい並び順を確認してね！',
      );
    }
  }

  bool _listsEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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
      AudioService.instance.playSe(
        newCombo >= AppConstants.comboThreshold
            ? AppAssets.seCombo
            : AppAssets.seCorrect,
      );
      state = state.copyWith(
        phase: BattlePhase.correct,
        enemyHp: newEnemyHp,
        comboCount: newCombo,
        maxCombo: newCombo > state.maxCombo ? newCombo : state.maxCombo,
        runMaxCombo: newCombo > state.runMaxCombo ? newCombo : state.runMaxCombo,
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
      AudioService.instance.playSe(AppAssets.seIncorrect);
      state = state.copyWith(
        phase: BattlePhase.incorrect,
        playerHp: newPlayerHp,
        comboCount: 0,
        totalWrong: state.totalWrong + 1,
        runNoMiss: false,
        selectedChoiceIndex: choiceIndex,
        wrongQuestionIndices: {...state.wrongQuestionIndices, state.currentQuestionIndex},
        conkoMessage: 'ドンマイ！覚えておいて！',
      );
    }
  }

  void nextQuestion() {
    if (state.enemyHp <= 0) {
      final records = _recordFloorClear();
      AudioService.instance.playSe(AppAssets.seVictory);
      state = state.copyWith(
        phase: BattlePhase.victory,
        conkoMessage: '${state.floor}階クリア！次の階へ！',
        isNewFloorRecord: records.isNewFloorRecord,
        isNewComboRecord: records.isNewComboRecord,
        isNewNoMissRecord: records.isNewNoMissRecord,
      );
      return;
    }
    if (state.playerHp <= 0) {
      SaveService.saveTowerBestFloor(state.floor);
      SaveService.saveTowerBestCombo(state.runMaxCombo);
      AudioService.instance.playSe(AppAssets.seDefeat);
      state = state.copyWith(
        phase: BattlePhase.defeat,
        conkoMessage: 'バグに飲み込まれた…${state.floor}階で力尽きた…',
      );
      return;
    }
    if (state.isLastQuestion) {
      final wrongIndices = state.wrongQuestionIndices;
      if (wrongIndices.isEmpty) {
        final records = _recordFloorClear();
        AudioService.instance.playSe(AppAssets.seVictory);
        state = state.copyWith(
          phase: BattlePhase.victory,
          conkoMessage: '全問正解！${state.floor}階クリア！',
          isNewFloorRecord: records.isNewFloorRecord,
          isNewComboRecord: records.isNewComboRecord,
          isNewNoMissRecord: records.isNewNoMissRecord,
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
    await _startFloor(
      state.floor + 1,
      state.playerHp,
      runMaxCombo: state.runMaxCombo,
      runNoMiss: state.runNoMiss,
    );
  }

  ({bool isNewFloorRecord, bool isNewComboRecord, bool isNewNoMissRecord})
      _recordFloorClear() {
    final prevBestFloor = SaveService.loadTowerBestFloor();
    final prevBestCombo = SaveService.loadTowerBestCombo();
    final prevBestNoMissFloor = SaveService.loadTowerBestNoMissFloor();

    SaveService.saveTowerBestFloor(state.floor);
    SaveService.saveTowerBestCombo(state.runMaxCombo);
    if (state.runNoMiss) {
      SaveService.saveTowerBestNoMissFloor(state.floor);
    }
    if (state.floor % 10 == 0) {
      SaveService.incrementTowerBossDefeats();
    }

    return (
      isNewFloorRecord: state.floor > prevBestFloor,
      isNewComboRecord: state.runMaxCombo > prevBestCombo,
      isNewNoMissRecord: state.runNoMiss && state.floor > prevBestNoMissFloor,
    );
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

/// 塔から撤退してワールドマップへ戻る（BGMをタイトル曲に戻す）
void _exitTowerToMap(BuildContext context) {
  AudioService.instance.playBgm(AppAssets.bgmTitle);
  context.go('/map');
}

// ─── Screen ───────────────────────────────────────────────

class InfiniteTowerScreen extends ConsumerStatefulWidget {
  const InfiniteTowerScreen({super.key});

  @override
  ConsumerState<InfiniteTowerScreen> createState() => _InfiniteTowerScreenState();
}

class _InfiniteTowerScreenState extends ConsumerState<InfiniteTowerScreen> {
  bool _started = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(towerProvider);
    final notifier = ref.read(towerProvider.notifier);

    if (!_started) {
      return _TowerMenuScreen(
        onStart: () {
          setState(() => _started = true);
          notifier.init();
        },
        onExit: () => _exitTowerToMap(context),
      );
    }

    if (state.phase == BattlePhase.ready) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0A1A),
        body: Center(child: CircularProgressIndicator(color: Colors.purple)),
      );
    }
    if (state.phase == BattlePhase.victory) {
      return _FloorClearScreen(
        floor: state.floor,
        runMaxCombo: state.runMaxCombo,
        isNewFloorRecord: state.isNewFloorRecord,
        isNewComboRecord: state.isNewComboRecord,
        isNewNoMissRecord: state.isNewNoMissRecord,
        onNext: () => notifier.goNextFloor(),
        onExit: () => _exitTowerToMap(context),
      );
    }
    if (state.phase == BattlePhase.defeat) {
      return _GameOverScreen(
        floor: state.floor,
        bestFloor: SaveService.loadTowerBestFloor(),
        runMaxCombo: state.runMaxCombo,
        onRetry: () => notifier.init(),
        onExit: () => _exitTowerToMap(context),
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
                        if (state.phase == BattlePhase.question ||
                            state.phase == BattlePhase.correct ||
                            state.phase == BattlePhase.incorrect)
                          state.currentQuestion.type == QuizType.sortC
                              ? SortPanel(
                                  quiz: state.currentQuestion,
                                  phase: state.phase,
                                  onSortSubmitted: (order) =>
                                      notifier.answerSort(order),
                                  onNext: () => notifier.nextQuestion(),
                                )
                              : (state.phase == BattlePhase.question
                                  ? _TowerChoices(
                                      choices: state.currentQuestion.choices,
                                      onSelect: (i) => notifier.answerQuestion(i),
                                    )
                                  : const SizedBox.shrink()),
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

// ─── Tower Menu ───────────────────────────────────────────

class _TowerMenuScreen extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onExit;
  const _TowerMenuScreen({required this.onStart, required this.onExit});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🗼', style: TextStyle(fontSize: 56)),
                const SizedBox(height: 8),
                const Text(
                  '無限塔',
                  style: TextStyle(
                    color: Colors.purple,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'バグの大地に伸びる、終わりなき試練の塔',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 24),
                const TowerRecordsCard(),
                const SizedBox(height: 16),
                const _TowerRulesCard(),
                const SizedBox(height: 32),
                _TowerBtn(label: '挑戦開始', color: Colors.purple, onTap: onStart),
                const SizedBox(height: 12),
                _TowerBtn(label: 'ワールドマップへ戻る', color: Colors.white38, onTap: onExit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TowerRulesCard extends StatelessWidget {
  const _TowerRulesCard();

  @override
  Widget build(BuildContext context) {
    const rules = [
      '・1階ずつ上昇する無限の挑戦。敵は階を追うごとに強くなる',
      '・5問1セット。正解で敵にダメージ、不正解でHPが減る',
      '・HPが0になるとそこで挑戦終了（到達階数が記録される）',
      '・10階ごとにボスフロアが出現',
      '・フロアクリアごとにHPが少し回復',
      '・1〜10階／11〜20階／21階以降でBGMが変化',
      '・自己ベスト更新時は記念演出と効果音でお知らせ',
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '◆ 遊び方',
            style: TextStyle(
              color: Colors.purple,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          for (final rule in rules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(rule,
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ),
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
          child: Pressable(
            onTap: () => onSelect(i),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.purple.withOpacity(0.18),
                    const Color(0xFF1A1A2E),
                  ],
                ),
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
          if (quiz.type != QuizType.sortC)
            Text('正解: ${quiz.choices.isNotEmpty ? quiz.choices[quiz.correctIndex] : ""}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(quiz.explanation,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 10),
          Pressable(
            onTap: onNext,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.purple.withOpacity(0.35),
                    Colors.purple.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.purple.withOpacity(0.6)),
                boxShadow: [
                  BoxShadow(color: Colors.purple.withOpacity(0.25), blurRadius: 8),
                ],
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
            onTap: () => _exitTowerToMap(context),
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
  final int runMaxCombo;
  final bool isNewFloorRecord;
  final bool isNewComboRecord;
  final bool isNewNoMissRecord;
  final VoidCallback onNext;
  final VoidCallback onExit;
  const _FloorClearScreen({
    required this.floor,
    required this.runMaxCombo,
    required this.isNewFloorRecord,
    required this.isNewComboRecord,
    required this.isNewNoMissRecord,
    required this.onNext,
    required this.onExit,
  });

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
    final hasNewRecord = isNewFloorRecord || isNewComboRecord || isNewNoMissRecord;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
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
                if (hasNewRecord) ...[
                  const SizedBox(height: 16),
                  _NewRecordBanner(
                    isNewFloorRecord: isNewFloorRecord,
                    isNewComboRecord: isNewComboRecord,
                    isNewNoMissRecord: isNewNoMissRecord,
                    runMaxCombo: runMaxCombo,
                  ),
                ],
                const SizedBox(height: 32),
                _TowerBtn(label: '${floor + 1}階へ進む', color: Colors.purple, onTap: onNext),
                const SizedBox(height: 12),
                _TowerBtn(label: 'ワールドマップへ戻る', color: Colors.white38, onTap: onExit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── New Record Banner ────────────────────────────────────

class _NewRecordBanner extends StatelessWidget {
  final bool isNewFloorRecord;
  final bool isNewComboRecord;
  final bool isNewNoMissRecord;
  final int runMaxCombo;
  const _NewRecordBanner({
    required this.isNewFloorRecord,
    required this.isNewComboRecord,
    required this.isNewNoMissRecord,
    required this.runMaxCombo,
  });

  @override
  Widget build(BuildContext context) {
    final lines = <String>[
      if (isNewFloorRecord) '🎉 最高到達階 更新！',
      if (isNewNoMissRecord) '✨ ノーミス最高到達階 更新！',
      if (isNewComboRecord) '🔥 最高コンボ 新記録！（$runMaxCombo連続）',
    ];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (_, value, child) => Transform.scale(scale: value, child: child),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.gold.withOpacity(0.25),
              Colors.orange.withOpacity(0.15),
            ],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.gold.withOpacity(0.6), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.4),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: lines
              .map((line) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      line,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }
}

// ─── Game Over ────────────────────────────────────────────

class _GameOverScreen extends StatelessWidget {
  final int floor;
  final int bestFloor;
  final int runMaxCombo;
  final VoidCallback onRetry;
  final VoidCallback onExit;
  const _GameOverScreen(
      {required this.floor,
      required this.bestFloor,
      required this.runMaxCombo,
      required this.onRetry,
      required this.onExit});

  @override
  Widget build(BuildContext context) {
    final isNewRecord = floor >= bestFloor;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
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
                const SizedBox(height: 24),
                TowerRecordsCard(currentRunCombo: runMaxCombo),
                const SizedBox(height: 32),
                _TowerBtn(label: '最初からやり直す', color: Colors.red, onTap: onRetry),
                const SizedBox(height: 12),
                _TowerBtn(label: 'ワールドマップへ戻る', color: Colors.white38, onTap: onExit),
              ],
            ),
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
    final glowColor = color == Colors.white38 ? Colors.white24 : color;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withOpacity(0.30), color.withOpacity(0.08)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.6)),
          boxShadow: [
            BoxShadow(
              color: glowColor.withOpacity(0.25),
              blurRadius: 8,
            ),
          ],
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
