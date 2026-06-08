/// クイズ問題の種類
enum QuizType {
  choiceA,   // タイプA: 4択選択
  fillB,     // タイプB: コード穴埋め
  sortC,     // タイプC: コード並び替え
  truefalseD, // タイプD: ○×
  debugE,    // タイプE: デバッグ
  codeF,     // タイプF: コード補完
}

/// クイズ1問
class Quiz {
  final String id;
  final QuizType type;
  final String text;          // 問題文
  final List<String> choices; // 選択肢（タイプAの場合）
  final int correctIndex;     // 正解のインデックス
  final String explanation;   // 解説
  final String concept;       // 対応する習得概念名
  final String? codeSnippet;  // コードスニペット（表示用）

  const Quiz({
    required this.id,
    required this.type,
    required this.text,
    required this.choices,
    required this.correctIndex,
    required this.explanation,
    required this.concept,
    this.codeSnippet,
  });

  /// IDから所属チャプターIDを抽出する（例: "ch3_q5" → 3）。
  /// 塔専用問題（tower_qN）などチャプターに属さない問題は -1 を返す。
  int get chapterIdFromId {
    final match = RegExp(r'^ch(\d+)_').firstMatch(id);
    if (match != null) return int.tryParse(match.group(1)!) ?? -1;
    return -1;
  }

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
        id: json['id'] as String,
        type: QuizType.values[json['type'] as int],
        text: json['text'] as String,
        choices: List<String>.from(json['choices'] as List),
        correctIndex: json['correct'] as int,
        explanation: json['explanation'] as String,
        concept: json['concept'] as String,
        codeSnippet: json['code'] as String?,
      );
}
