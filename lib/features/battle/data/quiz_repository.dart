import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/quiz.dart';

final quizRepositoryProvider = Provider((ref) => QuizRepository());

/// チャプターのバトルデータ
class BattleData {
  final String id;
  final String title;
  final List<Quiz> questions;

  const BattleData({
    required this.id,
    required this.title,
    required this.questions,
  });
}

/// チャプターデータ
class ChapterData {
  final int id;
  final String title;
  final EnemyData enemy;
  final List<BattleData> battles;

  const ChapterData({
    required this.id,
    required this.title,
    required this.enemy,
    required this.battles,
  });
}

/// 敵データ
class EnemyData {
  final String id;
  final String name;
  final String emoji;
  final int maxHp;

  const EnemyData({
    required this.id,
    required this.name,
    required this.emoji,
    required this.maxHp,
  });
}

class QuizRepository {
  List<ChapterData>? _cache;
  List<Quiz>? _towerCache;

  /// JSONを読み込んでチャプターデータを返す
  Future<List<ChapterData>> loadAllChapters() async {
    if (_cache != null) return _cache!;

    final jsonString =
        await rootBundle.loadString('assets/data/quiz_data.json');
    final data = json.decode(jsonString) as Map<String, dynamic>;
    final chapters = (data['chapters'] as List)
        .map((c) => _parseChapter(c as Map<String, dynamic>))
        .toList();

    _cache = chapters;
    return chapters;
  }

  /// 全問題をフラットなリストで返す（無限塔用）
  Future<List<Quiz>> loadAllQuestions() async {
    final chapters = await loadAllChapters();
    return chapters
        .expand((c) => c.battles.expand((b) => b.questions))
        .toList();
  }

  /// 塔専用問題を返す
  Future<List<Quiz>> loadTowerQuestions() async {
    if (_towerCache != null) return _towerCache!;
    final jsonString =
        await rootBundle.loadString('assets/data/quiz_data.json');
    final data = json.decode(jsonString) as Map<String, dynamic>;
    final raw = data['tower_questions'] as List? ?? [];
    _towerCache = raw
        .map((q) => _parseQuiz(q as Map<String, dynamic>))
        .toList();
    return _towerCache!;
  }

  /// 間違えたIDに対応するQuizオブジェクトを返す
  Future<List<Quiz>> loadQuizzesByIds(List<String> ids) async {
    final all = await loadAllQuestions();
    final tower = await loadTowerQuestions();
    final pool = [...all, ...tower];
    final idSet = ids.toSet();
    return pool.where((q) => idSet.contains(q.id)).toList();
  }

  /// 指定チャプターの最初のバトルデータを返す
  Future<BattleData> getBattle(int chapterId) async {
    final chapters = await loadAllChapters();
    final chapter = chapters.firstWhere((c) => c.id == chapterId);
    return chapter.battles.first;
  }

  /// 指定チャプターの敵データを返す
  Future<EnemyData> getEnemy(int chapterId) async {
    final chapters = await loadAllChapters();
    return chapters.firstWhere((c) => c.id == chapterId).enemy;
  }

  ChapterData _parseChapter(Map<String, dynamic> json) {
    return ChapterData(
      id: json['id'] as int,
      title: json['title'] as String,
      enemy: _parseEnemy(json['enemy'] as Map<String, dynamic>),
      battles: (json['battles'] as List)
          .map((b) => _parseBattle(b as Map<String, dynamic>))
          .toList(),
    );
  }

  EnemyData _parseEnemy(Map<String, dynamic> json) {
    return EnemyData(
      id: json['id'] as String,
      name: json['name'] as String,
      emoji: json['emoji'] as String,
      maxHp: json['maxHp'] as int,
    );
  }

  BattleData _parseBattle(Map<String, dynamic> json) {
    return BattleData(
      id: json['id'] as String,
      title: json['title'] as String,
      questions: (json['questions'] as List)
          .map((q) => _parseQuiz(q as Map<String, dynamic>))
          .toList(),
    );
  }

  Quiz _parseQuiz(Map<String, dynamic> json) {
    final typeInt = json['type'] as int;
    final quizType = QuizType.values[typeInt];

    // タイプC（並び替え）は sortLines を shuffle して correctOrder を計算
    if (quizType == QuizType.sortC) {
      final correctLines = List<String>.from(json['sortLines'] as List);
      final n = correctLines.length;
      final indices = List<int>.generate(n, (i) => i)..shuffle(Random());
      final shuffledLines = indices.map((i) => correctLines[i]).toList();
      // correctOrder[i] = shuffledLines の中で i 番目に正しい行のインデックス
      final correctOrder = List<int>.generate(n, (i) => indices.indexOf(i));

      return Quiz(
        id: json['id'] as String,
        type: quizType,
        text: json['text'] as String,
        choices: const [],
        correctIndex: 0,
        explanation: json['explanation'] as String,
        concept: json['concept'] as String,
        codeSnippet: json['code'] as String?,
        sortLines: shuffledLines,
        correctOrder: correctOrder,
      );
    }

    // タイプA/B/D/E: 選択肢をシャッフルして正解の位置を更新
    final originalChoices = List<String>.from(json['choices'] as List);
    final originalCorrect = json['correct'] as int;
    final correctText = originalChoices[originalCorrect];
    final shuffled = List<String>.from(originalChoices)..shuffle(Random());
    final newCorrectIndex = shuffled.indexOf(correctText);

    return Quiz(
      id: json['id'] as String,
      type: quizType,
      text: json['text'] as String,
      choices: shuffled,
      correctIndex: newCorrectIndex,
      explanation: json['explanation'] as String,
      concept: json['concept'] as String,
      codeSnippet: json['code'] as String?,
    );
  }
}
