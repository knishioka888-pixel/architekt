import '../../../shared/models/quiz.dart';

/// バトルの進行フェーズ
enum BattlePhase {
  ready,       // ロード中・開始前
  question,    // 問題表示中
  correct,     // 正解演出中
  incorrect,   // 不正解演出中
  victory,     // 勝利
  defeat,      // 敗北
}

/// バトル中の状態
class BattleState {
  final BattlePhase phase;
  final List<Quiz> questions;
  final int chapterId;
  final String chapterTitle;
  final String enemyName;
  final String enemyEmoji;
  final int currentQuestionIndex;
  final int enemyHp;
  final int enemyMaxHp;
  final int playerHp;
  final int playerMaxHp;
  final int timerSeconds;
  final int comboCount;
  final int turnCount;
  final int? selectedChoiceIndex;
  final int lastDamage;
  final bool wasCritical;
  final String conkoMessage;
  final Set<int> wrongQuestionIndices;
  final int totalCorrect;          // 正解した総回数（リピート含む）
  final int totalWrong;            // 間違えた総回数（リピート含む）
  final int maxCombo;              // 最大コンボ数
  final bool isHardMode;           // ハードモードフラグ
  final int originalQuestionCount; // バトル開始時の問題数（変化しない）
  final Set<String> solvedQuestionIds; // 一度でも正解した問題のID集合
  final List<Quiz> originalQuestions; // バトル開始時の全問リスト（変化しない）
  final int presentedCount;           // 実際に表示した問題数（ループ重複除く）
  final int totalRemainingSeconds;    // 正解時の残り秒の累計（タイムボーナス用）

  const BattleState({
    required this.phase,
    required this.questions,
    required this.chapterId,
    required this.chapterTitle,
    required this.enemyName,
    required this.enemyEmoji,
    required this.currentQuestionIndex,
    required this.enemyHp,
    required this.enemyMaxHp,
    required this.playerHp,
    required this.playerMaxHp,
    required this.timerSeconds,
    required this.comboCount,
    required this.turnCount,
    this.selectedChoiceIndex,
    this.lastDamage = 0,
    this.wasCritical = false,
    required this.conkoMessage,
    this.wrongQuestionIndices = const {},
    this.totalCorrect = 0,
    this.totalWrong = 0,
    this.maxCombo = 0,
    this.isHardMode = false,
    this.originalQuestionCount = 0,
    this.solvedQuestionIds = const {},
    this.originalQuestions = const [],
    this.presentedCount = 0,
    this.totalRemainingSeconds = 0,
  });

  bool get hasQuestions => questions.isNotEmpty;
  Quiz get currentQuestion => questions[currentQuestionIndex];
  bool get isLastQuestion => currentQuestionIndex >= questions.length - 1;
  double get enemyHpRatio => enemyMaxHp > 0 ? enemyHp / enemyMaxHp : 0;
  double get playerHpRatio => playerMaxHp > 0 ? playerHp / playerMaxHp : 0;

  BattleState copyWith({
    BattlePhase? phase,
    int? chapterId,
    String? chapterTitle,
    String? enemyName,
    String? enemyEmoji,
    List<Quiz>? questions,
    int? currentQuestionIndex,
    int? enemyHp,
    int? playerHp,
    int? timerSeconds,
    int? comboCount,
    int? turnCount,
    int? selectedChoiceIndex,
    int? lastDamage,
    bool? wasCritical,
    String? conkoMessage,
    Set<int>? wrongQuestionIndices,
    int? totalCorrect,
    int? totalWrong,
    int? maxCombo,
    bool? isHardMode,
    int? originalQuestionCount,
    Set<String>? solvedQuestionIds,
    List<Quiz>? originalQuestions,
    int? presentedCount,
    int? totalRemainingSeconds,
  }) =>
      BattleState(
        phase: phase ?? this.phase,
        questions: questions ?? this.questions,
        chapterId: chapterId ?? this.chapterId,
        chapterTitle: chapterTitle ?? this.chapterTitle,
        enemyName: enemyName ?? this.enemyName,
        enemyEmoji: enemyEmoji ?? this.enemyEmoji,
        currentQuestionIndex:
            currentQuestionIndex ?? this.currentQuestionIndex,
        enemyHp: enemyHp ?? this.enemyHp,
        enemyMaxHp: enemyMaxHp,
        playerHp: playerHp ?? this.playerHp,
        playerMaxHp: playerMaxHp,
        timerSeconds: timerSeconds ?? this.timerSeconds,
        comboCount: comboCount ?? this.comboCount,
        turnCount: turnCount ?? this.turnCount,
        selectedChoiceIndex: selectedChoiceIndex,
        lastDamage: lastDamage ?? this.lastDamage,
        wasCritical: wasCritical ?? this.wasCritical,
        conkoMessage: conkoMessage ?? this.conkoMessage,
        wrongQuestionIndices: wrongQuestionIndices ?? this.wrongQuestionIndices,
        totalCorrect: totalCorrect ?? this.totalCorrect,
        totalWrong: totalWrong ?? this.totalWrong,
        maxCombo: maxCombo ?? this.maxCombo,
        isHardMode: isHardMode ?? this.isHardMode,
        originalQuestionCount: originalQuestionCount ?? this.originalQuestionCount,
        solvedQuestionIds: solvedQuestionIds ?? this.solvedQuestionIds,
        originalQuestions: originalQuestions ?? this.originalQuestions,
        presentedCount: presentedCount ?? this.presentedCount,
        totalRemainingSeconds: totalRemainingSeconds ?? this.totalRemainingSeconds,
      );
}
