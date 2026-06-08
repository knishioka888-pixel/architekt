import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 習得済み概念1件
class LearnedConcept {
  final String id;       // 概念ID（quiz.concept を正規化したもの）
  final String name;     // 表示名
  final int chapterId;   // どのチャプターで習得したか
  final String chapterTitle;
  final String explanation; // 解説文

  const LearnedConcept({
    required this.id,
    required this.name,
    required this.chapterId,
    required this.chapterTitle,
    required this.explanation,
  });
}

/// 概念間のつながり（伏線と回収）
class ConceptLink {
  final String fromId;
  final String toId;
  final String linkLabel; // 「の進化形」「が基礎になる」など

  const ConceptLink({
    required this.fromId,
    required this.toId,
    required this.linkLabel,
  });
}

class JavaNoteState {
  final List<LearnedConcept> concepts;

  const JavaNoteState({required this.concepts});

  /// チャプター別にグループ化
  Map<int, List<LearnedConcept>> get byChapter {
    final map = <int, List<LearnedConcept>>{};
    for (final c in concepts) {
      map.putIfAbsent(c.chapterId, () => []).add(c);
    }
    return map;
  }

  int get totalCount => concepts.length;

  bool hasConcept(String id) => concepts.any((c) => c.id == id);
}

class JavaNoteNotifier extends Notifier<JavaNoteState> {
  @override
  JavaNoteState build() => const JavaNoteState(concepts: []);

  void addConcept(LearnedConcept concept) {
    if (state.hasConcept(concept.id)) return; // 重複追加しない
    state = JavaNoteState(concepts: [...state.concepts, concept]);
  }

  /// バトル終了時にまとめて追加
  void addConceptsFromBattle(List<LearnedConcept> newConcepts) {
    final toAdd = newConcepts.where((c) => !state.hasConcept(c.id)).toList();
    if (toAdd.isEmpty) return;
    state = JavaNoteState(concepts: [...state.concepts, ...toAdd]);
  }
}

final javaNoteProvider =
    NotifierProvider<JavaNoteNotifier, JavaNoteState>(JavaNoteNotifier.new);

/// 概念間の繋がり定義（ゲームデザインv2の伏線回収設計）
const conceptLinks = [
  ConceptLink(fromId: 'int型', toId: 'クラスのフィールド', linkLabel: 'クラスの中の変数へ'),
  ConceptLink(fromId: '変数宣言と代入', toId: 'クラスのフィールド', linkLabel: '設計図の中の変数へ'),
  ConceptLink(fromId: 'int型', toId: 'ArrayList', linkLabel: '伸びる配列へ'),
  ConceptLink(fromId: 'if-else文', toId: '三項演算子', linkLabel: '短縮形'),
  ConceptLink(fromId: '比較演算子（==）', toId: 'if-else文', linkLabel: '条件に使う'),
  ConceptLink(fromId: '論理AND演算子（&&）', toId: 'if-else文', linkLabel: '複合条件'),
];
