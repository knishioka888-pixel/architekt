import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:architekt/features/battle/presentation/battle_notifier.dart';
import 'package:architekt/features/battle/presentation/widgets/sort_panel.dart';
import 'package:architekt/features/battle/presentation/widgets/quiz_panel.dart';
import 'package:architekt/features/battle/domain/battle_state.dart';
import 'package:architekt/shared/models/quiz.dart';
import 'package:architekt/core/constants/app_constants.dart';
import 'package:architekt/core/services/save_service.dart';

// ---------------------------------------------------------------------------
// テスト用ヘルパー
// ---------------------------------------------------------------------------

Quiz makeSortQuiz({
  String id = 'ch2_sort_test',
  List<String> sortLines = const ['行1', '行2', '行3'],
  List<int> correctOrder = const [0, 1, 2],
}) =>
    Quiz(
      id: id,
      type: QuizType.sortC,
      text: '正しい順番に並べよう',
      choices: const [],
      correctIndex: 0,
      explanation: '解説',
      concept: 'concept',
      sortLines: sortLines,
      correctOrder: correctOrder,
    );

ProviderContainer makeContainer({required BattleState initialState}) {
  final container = ProviderContainer();
  container.read(battleProvider.notifier).state = initialState;
  return container;
}

BattleState questionState({
  required List<Quiz> questions,
  int enemyHp = 100,
  int playerHp = 100,
  int currentQuestionIndex = 0,
  int timerSeconds = AppConstants.criticalTimerThreshold - 1,
}) =>
    BattleState(
      phase: BattlePhase.question,
      questions: questions,
      chapterId: 2,
      chapterTitle: 'テストチャプター',
      enemyName: 'テスト敵',
      enemyEmoji: '👾',
      currentQuestionIndex: currentQuestionIndex,
      enemyHp: enemyHp,
      enemyMaxHp: 100,
      playerHp: playerHp,
      playerMaxHp: AppConstants.playerMaxHp,
      timerSeconds: timerSeconds,
      comboCount: 0,
      turnCount: 0,
      conkoMessage: 'テスト',
    );

// ---------------------------------------------------------------------------
// テスト本体
// ---------------------------------------------------------------------------

void main() {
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

  late ProviderContainer container;
  tearDown(() => container.dispose());

  group('answerSort（並び替え問題）', () {
    test('正しい順序のとき敵HPが減りphaseがcorrectになる', () {
      final quiz = makeSortQuiz(correctOrder: const [0, 1, 2]);
      container = makeContainer(
        initialState: questionState(questions: [quiz], enemyHp: 100),
      );

      container.read(battleProvider.notifier).answerSort([0, 1, 2]);

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.correct);
      expect(s.enemyHp, 100 - AppConstants.correctDamage);
    });

    test('間違った順序のときプレイヤーHPが減りphaseがincorrectになる', () {
      final quiz = makeSortQuiz(correctOrder: const [0, 1, 2]);
      container = makeContainer(
        initialState: questionState(questions: [quiz], playerHp: 100),
      );

      container.read(battleProvider.notifier).answerSort([1, 0, 2]);

      final s = container.read(battleProvider);
      expect(s.phase, BattlePhase.incorrect);
      expect(s.playerHp, 100 - AppConstants.incorrectDamage);
    });
  });

  group('SortPanel ウィジェット', () {
    testWidgets('並び替え対象の行と確定ボタンが表示され、確定で現在の順序が渡される',
        (tester) async {
      final quiz = makeSortQuiz();
      List<int>? submitted;

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: SortPanel(
            quiz: quiz,
            phase: BattlePhase.question,
            onSortSubmitted: (order) => submitted = order,
            onNext: () {},
          ),
        ),
      ));

      expect(find.text('行1'), findsOneWidget);
      expect(find.text('行2'), findsOneWidget);
      expect(find.text('行3'), findsOneWidget);
      expect(find.text('この順番で確定！'), findsOneWidget);

      await tester.tap(find.text('この順番で確定！'));
      await tester.pump();

      expect(submitted, [0, 1, 2]);
    });

    testWidgets('不正解後は正しい並び順と次へボタンが表示される', (tester) async {
      final quiz = makeSortQuiz(
        sortLines: const ['A', 'B', 'C'],
        correctOrder: const [2, 0, 1],
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SortPanel(
            quiz: quiz,
            phase: BattlePhase.incorrect,
            onSortSubmitted: (_) {},
            onNext: () {},
          ),
        ),
      ));

      expect(find.text('正しい並び順:'), findsOneWidget);
      expect(find.text('次へ →'), findsOneWidget);
    });
  });

  group('QuizPanel タイプバッジ', () {
    testWidgets('穴埋め(fillB)・並び替え(sortC)・デバッグ(debugE)でバッジが表示される',
        (tester) async {
      final cases = {
        QuizType.fillB: '穴埋め',
        QuizType.sortC: '並び替え',
        QuizType.debugE: 'デバッグ',
      };

      for (final entry in cases.entries) {
        final quiz = Quiz(
          id: 'q_${entry.key.name}',
          type: entry.key,
          text: 'テスト問題',
          choices: const ['A', 'B', 'C', 'D'],
          correctIndex: 0,
          explanation: '',
          concept: 'concept',
          codeSnippet: entry.key == QuizType.fillB ? 'for ([___] i = 0;)' : null,
        );

        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: QuizPanel(quiz: quiz)),
        ));

        expect(find.text(entry.value), findsOneWidget,
            reason: '${entry.key} で「${entry.value}」バッジが表示されること');
      }
    });

    testWidgets('choiceA(通常問題)ではタイプバッジが表示されない', (tester) async {
      final quiz = Quiz(
        id: 'q_normal',
        type: QuizType.choiceA,
        text: 'テスト問題',
        choices: const ['A', 'B', 'C', 'D'],
        correctIndex: 0,
        explanation: '',
        concept: 'concept',
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: QuizPanel(quiz: quiz)),
      ));

      expect(find.text('穴埋め'), findsNothing);
      expect(find.text('並び替え'), findsNothing);
      expect(find.text('デバッグ'), findsNothing);
    });
  });
}
