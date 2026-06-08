/// ゲームの定数定義
class AppConstants {
  // バトル
  static const int playerMaxHp = 100;
  static const int playerMaxSp = 50;
  static const int defaultTimerSeconds = 15;
  static const int questionsPerBattle = 5;
  static const int comboThreshold = 3;       // コンボボーナス発動の連続正解数
  static const double criticalMultiplier = 1.5; // クリティカルヒット倍率

  // ダメージ
  static const int correctDamage = 20;       // 正解時の敵へのダメージ
  static const int incorrectDamage = 15;     // 不正解時のプレイヤーへのダメージ
  static const int criticalTimerThreshold = 7; // 制限時間の半分以内（秒）

  // EXP
  static const int expPerWin = 50;
  static const int expPerCombo = 10;

  // SP
  static const int spPerWin = 10;
  static const int hintSpCost = 15;
}
