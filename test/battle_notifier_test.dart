import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:architekt/features/battle/presentation/battle_notifier.dart';
import 'package:architekt/features/battle/domain/battle_state.dart';
import 'package:architekt/shared/models/quiz.dart';
import 'package:architekt/core/constants/app_constants.dart';
import 'package:architekt/core/services/save_service.dart';

// ---------------------------------------------------------------------------
// テスト用ヘルパー
// ---------------------------------------------------------------------------

/// テスト用 Quiz を生成する。correctIndex のデフォルトは 0。
Quiz makeQuiz({
  String id = 'q1',
  int correctIndex = 0,
}) =>
    Quiz(
      id: id,
      type: QuizType.choiceA,
      text: 'テスト問題 $id',
      choices: ['A', 'B', 'C', 'D'],
      correctIndex: correctIndex,
      explanation: '解説',
      concept: 'concept',
    );

/// 複数問のクイズリストを生成する。
List<Quiz> makeQuizList(int count) =>
    List.generate(count, (i) => makeQuiz(id: 'q${i + 1}', correctIndex: 0));

/// ProviderContainer を生成し、BattleNotifier の state を直接テスト用の値に
/// 差し替えた状態で返す。
ProviderContainer makeContainer({
  required BattleState initialState,
}) {
  final container = ProviderContainer();
  // build() が呼ばれて _loadingState() がセットされた後に、
  // テスト用の状態で上書きする。
  container.read(battleProvider.notifier).state = initialState;
  return container;
}

/// question フェーズ・通常タイマー値（クリティカルにならない）で開始する状態を返す。
BattleState questionState({
  required List<Quiz> questions,
  int enemyHp = 100,
  int playerHp = 100,
  int currentQuestionIndex = 0,
  int timerSeconds = AppConstants.criticalTimerThreshold - 1, // クリティカルなし
  int comboCount = 0,
}) =>
    BattleState(
      phase: BattlePhase.question,
      questions: questions,
      chapterId: 1,
      chapterTitle: 'テストチャプター',
      enemyName: 'テスト敵',
      enemyEmoji: '👾',
      currentQuestionIndex: currentQuestionIndex,
      enemyHp: enemyHp,
      enemyMaxHp: 100,
      playerHp: playerHp,
      playerMaxHp: AppConstants.playerMaxHp,
      timerSeconds: timerSeconds,
      comboCount: comboCount,
      turnCount: 0,
      conkoMessage: 'テスト',
    );

// ---------------------------------------------------------------------------
// テスト本体
// ---------------------------------------------------------------------------

void main() {
  // BattleNotifier が SaveService（Hive）を参照するため、テスト用の一時ボックスを用意する
  late Directory hiveDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    hiveDir = await Directory.systemTemp.createTemp('architekt_hive_test');
    Hive.init(hiveDir.path);
    await SaveService.init();
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
  });

  // 各テスト後に Container を破棄する
  late ProviderContainer container;

  tearDown(() => container.dispose());

  // -------------------------------------------------------------------------
  // 1. 正解時 — 敵 HP が correctDamage 分減少する
  // -------------------------------------------------------------------------
  group('正解時', () {
    test('敵 HP が correctDamage(${AppConstants.correctDamage}) 分減少する', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: 100,
          // クリティカルが発動しないタイマー値
          timerSeconds: AppConstants.criticalTimerThreshold - 1,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(0); // 正解

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.correct);
      expect(s.enemyHp, 100 - AppConstants.correctDamage);
      expect(s.lastDamage, AppConstants.correctDamage);
      expect(s.wasCritical, false);
    });
  });

  // -------------------------------------------------------------------------
  // 2. 不正解時 — プレイヤー HP が incorrectDamage 分減少する
  // -------------------------------------------------------------------------
  group('不正解時', () {
    test('プレイヤー HP が incorrectDamage(${AppConstants.incorrectDamage}) 分減少する',
        () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          playerHp: 100,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(1); // 不正解（index=1）

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.incorrect);
      expect(s.playerHp, 100 - AppConstants.incorrectDamage);
      expect(s.comboCount, 0); // コンボリセット
    });
  });

  // -------------------------------------------------------------------------
  // 3. タイムアウト（choiceIndex = -1）— 不正解扱いになる
  // -------------------------------------------------------------------------
  group('タイムアウト', () {
    test('choiceIndex = -1 で answerQuestion() を呼ぶと不正解扱いになる', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          playerHp: 100,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(-1); // タイムアウト

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.incorrect);
      expect(s.playerHp, 100 - AppConstants.incorrectDamage);
    });
  });

  // -------------------------------------------------------------------------
  // 4. クリティカルヒット — timerSeconds >= criticalTimerThreshold 時に 1.5 倍
  // -------------------------------------------------------------------------
  group('クリティカルヒット', () {
    test(
        'timerSeconds >= criticalTimerThreshold のとき敵ダメージが '
        '${AppConstants.correctDamage} × ${AppConstants.criticalMultiplier} になる',
        () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: 100,
          // クリティカル発動する値
          timerSeconds: AppConstants.criticalTimerThreshold,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(0); // 正解

      final s = container.read(battleProvider);
      final expectedDamage =
          (AppConstants.correctDamage * AppConstants.criticalMultiplier).toInt();

      expect(s.phase, BattlePhase.correct);
      expect(s.wasCritical, true);
      expect(s.lastDamage, expectedDamage);
      expect(s.enemyHp, 100 - expectedDamage);
    });

    test('timerSeconds < criticalTimerThreshold のときクリティカルは発動しない', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: 100,
          timerSeconds: AppConstants.criticalTimerThreshold - 1,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(0);

      final s = container.read(battleProvider);
      expect(s.wasCritical, false);
      expect(s.lastDamage, AppConstants.correctDamage);
    });
  });

  // -------------------------------------------------------------------------
  // 5. 敵 HP が 0 になったとき — nextQuestion() で victory になる
  // -------------------------------------------------------------------------
  group('敵 HP 0 で勝利', () {
    test('敵 HP が 0 の状態で nextQuestion() を呼ぶと phase が victory になる', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: 0, // すでに 0
        ).copyWith(phase: BattlePhase.correct),
      );

      container.read(battleProvider.notifier).nextQuestion();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.victory);
    });

    test('正解で敵 HP が 0 になった後に nextQuestion() を呼ぶと victory になる', () {
      final quiz = makeQuiz(correctIndex: 0);
      // 敵 HP をダメージちょうどに設定
      final initialEnemyHp = AppConstants.correctDamage;
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: initialEnemyHp,
          timerSeconds: AppConstants.criticalTimerThreshold - 1,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(0);
      expect(container.read(battleProvider).enemyHp, 0);

      container.read(battleProvider.notifier).nextQuestion();
      expect(container.read(battleProvider).phase, BattlePhase.victory);
    });
  });

  // -------------------------------------------------------------------------
  // 6. プレイヤー HP が 0 になったとき — nextQuestion() で defeat になる
  // -------------------------------------------------------------------------
  group('プレイヤー HP 0 で敗北', () {
    test('プレイヤー HP が 0 の状態で nextQuestion() を呼ぶと phase が defeat になる', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          playerHp: 0, // すでに 0
        ).copyWith(phase: BattlePhase.incorrect),
      );

      container.read(battleProvider.notifier).nextQuestion();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.defeat);
    });

    test('不正解でプレイヤー HP が 0 になった後に nextQuestion() を呼ぶと defeat になる', () {
      final quiz = makeQuiz(correctIndex: 0);
      // HP をダメージちょうどに設定
      final initialPlayerHp = AppConstants.incorrectDamage;
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          playerHp: initialPlayerHp,
        ),
      );

      container.read(battleProvider.notifier).answerQuestion(1); // 不正解
      expect(container.read(battleProvider).playerHp, 0);

      container.read(battleProvider.notifier).nextQuestion();
      expect(container.read(battleProvider).phase, BattlePhase.defeat);
    });
  });

  // -------------------------------------------------------------------------
  // 7. 問題ループ — 最後の問題で nextQuestion() を呼ぶと index が 0 に戻る
  // -------------------------------------------------------------------------
  group('問題ループ', () {
    test('間違えた問題が無い状態で最後の問題に到達すると、敵HPに関わらず'
        ' victory になる（全問正解ボーナス）', () {
      const questionCount = 3;
      final questions = makeQuizList(questionCount);
      final lastIndex = questionCount - 1;

      container = makeContainer(
        initialState: questionState(
          questions: questions,
          enemyHp: 100, // まだ倒せていない
          currentQuestionIndex: lastIndex,
        ).copyWith(phase: BattlePhase.correct, wrongQuestionIndices: {}),
      );

      container.read(battleProvider.notifier).nextQuestion();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.victory);
    });

    test('間違えた問題が残っている状態で最後の問題に到達すると、'
        'その問題のみで currentQuestionIndex が 0 に戻りループする', () {
      const questionCount = 3;
      final questions = makeQuizList(questionCount);
      final lastIndex = questionCount - 1;

      container = makeContainer(
        initialState: questionState(
          questions: questions,
          enemyHp: 100, // まだ倒せていない
          currentQuestionIndex: lastIndex,
        ).copyWith(phase: BattlePhase.correct, wrongQuestionIndices: {1}),
      );

      container.read(battleProvider.notifier).nextQuestion();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.question);
      expect(s.currentQuestionIndex, 0); // 先頭に戻る
      expect(s.questions.length, 1); // 間違えた問題のみに絞られる
      expect(s.wrongQuestionIndices, isEmpty); // リセットされる
    });

    test('最後でない問題では nextQuestion() で index が 1 増加する', () {
      const questionCount = 3;
      final questions = makeQuizList(questionCount);

      container = makeContainer(
        initialState: questionState(
          questions: questions,
          enemyHp: 100,
          currentQuestionIndex: 0,
        ).copyWith(phase: BattlePhase.correct),
      );

      container.read(battleProvider.notifier).nextQuestion();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.question);
      expect(s.currentQuestionIndex, 1);
    });
  });

  // -------------------------------------------------------------------------
  // 8. reset() — 状態が初期値（ready フェーズ）に戻る
  // -------------------------------------------------------------------------
  group('reset()', () {
    test('バトル進行後に reset() を呼ぶと state が ready フェーズの初期値に戻る', () {
      final quiz = makeQuiz(correctIndex: 0);
      container = makeContainer(
        initialState: questionState(
          questions: [quiz],
          enemyHp: 50,
          playerHp: 70,
          timerSeconds: 5,
          comboCount: 3,
        ),
      );

      // 何らかの操作後に reset
      container.read(battleProvider.notifier).answerQuestion(0);
      container.read(battleProvider.notifier).reset();

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.ready);
      expect(s.questions, isEmpty);
      expect(s.enemyHp, 100);
      expect(s.playerHp, AppConstants.playerMaxHp);
      expect(s.timerSeconds, AppConstants.defaultTimerSeconds);
      expect(s.comboCount, 0);
      expect(s.turnCount, 0);
    });

    test('reset() を呼ぶと currentQuestionIndex が 0 に戻る', () {
      final questions = makeQuizList(3);
      container = makeContainer(
        initialState: questionState(
          questions: questions,
          currentQuestionIndex: 2,
        ),
      );

      container.read(battleProvider.notifier).reset();

      expect(container.read(battleProvider).currentQuestionIndex, 0);
    });
  });
}
