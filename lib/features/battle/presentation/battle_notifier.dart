import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/battle_state.dart';
import '../data/quiz_repository.dart';
import '../../../shared/models/quiz.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/save_service.dart';

final battleProvider =
    NotifierProvider<BattleNotifier, BattleState>(BattleNotifier.new);

class BattleNotifier extends Notifier<BattleState> {
  Timer? _timer;

  @override
  BattleState build() {
    ref.onDispose(() => _timer?.cancel());
    return _loadingState();
  }

  /// バトル状態をリセット（画面再入時に前回状態を消去）
  void reset() {
    _timer?.cancel();
    state = _loadingState();
  }

  BattleState _loadingState() => BattleState(
        phase: BattlePhase.ready,
        questions: const [],
        chapterId: 0,
        chapterTitle: '',
        enemyName: '...',
        enemyEmoji: '👾',
        currentQuestionIndex: 0,
        enemyHp: 100,
        enemyMaxHp: 100,
        playerHp: AppConstants.playerMaxHp,
        playerMaxHp: AppConstants.playerMaxHp,
        timerSeconds: GameSettings.timerSeconds,
        comboCount: 0,
        turnCount: 0,
        conkoMessage: '準備中...',
        totalCorrect: 0,
        totalWrong: 0,
        maxCombo: 0,
        isHardMode: SaveService.loadHardMode(),
      );

  /// チャプターIDを受け取ってバトルデータをロード＆開始
  Future<void> loadAndStart(int chapterId) async {
    try {
      final repo = ref.read(quizRepositoryProvider);
      final chapters = await repo.loadAllChapters();
      final chapter = chapters.firstWhere((c) => c.id == chapterId);
      final battle = chapter.battles.first;
      final enemy = chapter.enemy;

    final hardMode = SaveService.loadHardMode();
    final startHp = hardMode
        ? (AppConstants.playerMaxHp * 0.6).round()
        : AppConstants.playerMaxHp;
    // 敵HPを問題数×ダメージ量に連動（全問正解でちょうど倒せる設計）
    final questionCount = battle.questions.length;
    final enemyHp = (questionCount * AppConstants.correctDamage * 0.8).round();
    state = BattleState(
      phase: BattlePhase.question,
      questions: battle.questions,
      chapterId: chapterId,
      chapterTitle: chapter.title,
      enemyName: enemy.name,
      enemyEmoji: enemy.emoji,
      currentQuestionIndex: 0,
      enemyHp: enemyHp,
      enemyMaxHp: enemyHp,
      playerHp: startHp,
      playerMaxHp: startHp,
      timerSeconds: GameSettings.timerSeconds,
      comboCount: 0,
      turnCount: 0,
      conkoMessage: hardMode ? '【HARD】最初の問題だよ！' : '最初の問題だよ！',
      totalCorrect: 0,
      totalWrong: 0,
      maxCombo: 0,
      isHardMode: hardMode,
      originalQuestionCount: battle.questions.length,
      solvedQuestionIds: {},
      originalQuestions: battle.questions,
      presentedCount: 1,
      totalRemainingSeconds: 0,
    );
    _startTimer();
    } catch (e) {
      // エラー時もquestionフェーズに移行してエラーメッセージを表示
      state = BattleState(
        phase: BattlePhase.question,
        questions: [
          const Quiz(
            id: 'error',
            type: QuizType.choiceA,
            text: 'データの読み込みに失敗しました。アプリを再読み込みしてください。',
            choices: ['再試行', '', '', ''],
            correctIndex: 0,
            explanation: '',
            concept: '',
          ),
        ],
        chapterId: chapterId,
        chapterTitle: 'エラー',
        enemyName: 'エラー',
        enemyEmoji: '❌',
        currentQuestionIndex: 0,
        enemyHp: 1,
        enemyMaxHp: 1,
        playerHp: AppConstants.playerMaxHp,
        playerMaxHp: AppConstants.playerMaxHp,
        timerSeconds: 9999,
        comboCount: 0,
        turnCount: 0,
        conkoMessage: 'エラー: $e',
      );
    }
  }

  /// 選択肢を選ぶ
  void answerQuestion(int choiceIndex) {
    if (state.phase != BattlePhase.question) return;
    _timer?.cancel();

    final isCorrect = choiceIndex == state.currentQuestion.correctIndex;
    final isCritical =
        state.timerSeconds >= AppConstants.criticalTimerThreshold;

    // 正誤を永続記録
    SaveService.recordQuizResult(
      state.currentQuestion.id,
      state.chapterId,
      isCorrect,
    );

    if (isCorrect) {
      final damage = isCritical
          ? (AppConstants.correctDamage * AppConstants.criticalMultiplier)
              .toInt()
          : AppConstants.correctDamage;
      final newEnemyHp =
          (state.enemyHp - damage).clamp(0, state.enemyMaxHp);
      final newCombo = state.comboCount + 1;
      final newMaxCombo = newCombo > state.maxCombo ? newCombo : state.maxCombo;
      final newSolved = {...state.solvedQuestionIds, state.currentQuestion.id};

      state = state.copyWith(
        phase: BattlePhase.correct,
        enemyHp: newEnemyHp,
        comboCount: newCombo,
        maxCombo: newMaxCombo,
        totalCorrect: state.totalCorrect + 1,
        solvedQuestionIds: newSolved,
        totalRemainingSeconds: state.totalRemainingSeconds + state.timerSeconds,
        selectedChoiceIndex: choiceIndex,
        lastDamage: damage,
        wasCritical: isCritical,
        conkoMessage: newCombo >= AppConstants.comboThreshold
            ? '$newCombo連続！コンボボーナス！'
            : 'よし！正解！その通り！',
      );
    } else {
      final newPlayerHp =
          (state.playerHp - AppConstants.incorrectDamage)
              .clamp(0, state.playerMaxHp);

      // 間違えた問題のインデックスを記録
      final newWrong = {...state.wrongQuestionIndices, state.currentQuestionIndex};

      state = state.copyWith(
        phase: BattlePhase.incorrect,
        playerHp: newPlayerHp,
        comboCount: 0,
        totalWrong: state.totalWrong + 1,
        selectedChoiceIndex: choiceIndex,
        wrongQuestionIndices: newWrong,
        conkoMessage:
            'ドンマイ！正解は${_correctLabel()}だよ、覚えておいて！',
      );
    }
  }

  /// 演出終了後に次の問題へ進む
  void nextQuestion() {
    if (state.enemyHp <= 0) {
      state = state.copyWith(
          phase: BattlePhase.victory, conkoMessage: 'やった！勝ったよ！');
      return;
    }
    if (state.playerHp <= 0) {
      state = state.copyWith(
          phase: BattlePhase.defeat, conkoMessage: 'バグに飲み込まれた…');
      return;
    }

    if (state.isLastQuestion) {
      // 全問終了：間違えた問題のみに絞ってループ
      final wrongIndices = state.wrongQuestionIndices;
      if (wrongIndices.isEmpty) {
        // 全問正解 → 敵HPに関係なく勝利
        state = state.copyWith(
          phase: BattlePhase.victory,
          conkoMessage: '全問正解！完璧だよ！',
        );
        return;
      }
      // 間違えた問題のみ新しいquestionsリストとして再セット（presentedCountは変えない）
      final wrongQuestions = wrongIndices
          .map((i) => state.questions[i])
          .toList();
      state = state.copyWith(
        phase: BattlePhase.question,
        questions: wrongQuestions,
        currentQuestionIndex: 0,
        wrongQuestionIndices: {},
        turnCount: state.turnCount + 1,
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
      presentedCount: state.presentedCount + 1,
      turnCount: state.turnCount + 1,
      timerSeconds: GameSettings.timerSeconds,
      selectedChoiceIndex: null,
      conkoMessage: state.playerHpRatio < 0.3
          ? '大丈夫？焦らなくていいよ'
          : '次の問題だよ！',
    );
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    final secs = state.isHardMode
        ? (GameSettings.timerSeconds / 2).ceil()
        : GameSettings.timerSeconds;
    state = state.copyWith(timerSeconds: secs);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timerSeconds <= 1) {
        timer.cancel();
        answerQuestion(-1);
      } else {
        state = state.copyWith(timerSeconds: state.timerSeconds - 1);
      }
    });
  }

  /// タイプC（並び替え）の回答を処理する
  void answerSort(List<int> userOrder) {
    if (state.phase != BattlePhase.question) return;
    _timer?.cancel();

    final correct = state.currentQuestion.correctOrder;
    if (correct == null) return;

    final isCorrect = _listsEqual(userOrder, correct);
    final isCritical = state.timerSeconds >= AppConstants.criticalTimerThreshold;

    SaveService.recordQuizResult(
      state.currentQuestion.id,
      state.chapterId,
      isCorrect,
    );

    if (isCorrect) {
      final damage = isCritical
          ? (AppConstants.correctDamage * AppConstants.criticalMultiplier).toInt()
          : AppConstants.correctDamage;
      final newEnemyHp = (state.enemyHp - damage).clamp(0, state.enemyMaxHp);
      final newCombo = state.comboCount + 1;
      final newMaxCombo = newCombo > state.maxCombo ? newCombo : state.maxCombo;
      final newSolved = {...state.solvedQuestionIds, state.currentQuestion.id};

      state = state.copyWith(
        phase: BattlePhase.correct,
        enemyHp: newEnemyHp,
        comboCount: newCombo,
        maxCombo: newMaxCombo,
        totalCorrect: state.totalCorrect + 1,
        solvedQuestionIds: newSolved,
        totalRemainingSeconds: state.totalRemainingSeconds + state.timerSeconds,
        lastDamage: damage,
        wasCritical: isCritical,
        conkoMessage: newCombo >= AppConstants.comboThreshold
            ? '$newCombo連続！コンボボーナス！'
            : 'よし！並び順も完璧！',
      );
    } else {
      final newPlayerHp =
          (state.playerHp - AppConstants.incorrectDamage).clamp(0, state.playerMaxHp);
      final newWrong = {...state.wrongQuestionIndices, state.currentQuestionIndex};

      state = state.copyWith(
        phase: BattlePhase.incorrect,
        playerHp: newPlayerHp,
        comboCount: 0,
        totalWrong: state.totalWrong + 1,
        wrongQuestionIndices: newWrong,
        conkoMessage: 'ドンマイ！正しい並び順を確認してみて！',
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

  String _correctLabel() {
    const labels = ['A', 'B', 'C', 'D'];
    final idx = state.currentQuestion.correctIndex;
    return idx >= 0 && idx < labels.length ? labels[idx] : '?';
  }

}
