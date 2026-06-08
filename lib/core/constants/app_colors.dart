import 'package:flutter/material.dart';

/// ARCHITEKTのカラーパレット
/// 世界観：廃墟・バグに侵食された暗い世界。正解すると光が戻る。
class AppColors {
  // 背景
  static const Color background = Color(0xFF0D0D1A); // 深い闇色
  static const Color surface = Color(0xFF1A1A2E);    // カード・パネル背景

  // メインカラー
  static const Color primary = Color(0xFF4FC3F7);    // コードの青い光
  static const Color accent = Color(0xFF69F0AE);     // 正解の緑

  // テキスト
  static const Color textPrimary = Color(0xFFE0E0E0);
  static const Color textSecondary = Color(0xFF9E9E9E);

  // バトル専用
  static const Color hpGreen = Color(0xFF69F0AE);    // プレイヤーHP
  static const Color hpRed = Color(0xFFEF5350);      // 敵HP・ダメージ
  static const Color spBlue = Color(0xFF40C4FF);     // SPゲージ
  static const Color correctFlash = Color(0xFF69F0AE);
  static const Color incorrectFlash = Color(0xFFEF5350);

  // UI
  static const Color buttonBorder = Color(0xFF4FC3F7);
  static const Color gold = Color(0xFFFFD54F);        // EXP・コンボ
}
