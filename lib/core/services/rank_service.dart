import 'package:flutter/material.dart';

/// ランク計算・スコア計算サービス
class RankService {
  /// スコア計算
  /// - 正答率（uniqueCorrect / presentedCount）× 60点
  /// - コンボ（maxCombo / presentedCount）× 30点
  /// - タイムボーナス（totalRemainingSeconds / max可能秒）× 20点（上乗せ・上限100）
  static int calcScore({
    required int uniqueCorrect,
    required int presentedCount,
    required int maxCombo,
    required int totalRemainingSeconds,
    required int timerSecondsPerQuestion,
    required bool isHardMode,
  }) {
    if (presentedCount == 0) return 0;
    final accuracyScore = (uniqueCorrect / presentedCount * 60).round().clamp(0, 60);
    final comboScore = ((maxCombo / presentedCount).clamp(0.0, 1.0) * 30).round();
    final maxSecs = presentedCount * timerSecondsPerQuestion;
    final timeBonus = maxSecs > 0
        ? ((totalRemainingSeconds / maxSecs).clamp(0.0, 1.0) * 20).round()
        : 0;
    final base = (accuracyScore + comboScore + timeBonus).clamp(0, 100);
    return isHardMode ? (base * 1.2).round().clamp(0, 100) : base;
  }

  static String scoreToRank(int score) {
    if (score >= 85) return 'S';
    if (score >= 70) return 'A';
    if (score >= 50) return 'B';
    if (score >= 30) return 'C';
    return 'D';
  }

  static String rankLabel(String rank) {
    switch (rank) {
      case 'S': return '★ S RANK';
      case 'A': return '▲ A RANK';
      case 'B': return '■ B RANK';
      case 'C': return '● C RANK';
      default:  return '▼ D RANK';
    }
  }

  static Color rankColor(String rank) {
    switch (rank) {
      case 'S': return const Color(0xFFFFD700);
      case 'A': return const Color(0xFF00CFFF);
      case 'B': return const Color(0xFF44FF88);
      case 'C': return const Color(0xFFFFAA00);
      default:  return const Color(0xFFFF4444);
    }
  }
}
