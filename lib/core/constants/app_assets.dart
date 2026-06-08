/// アセットパス定数
///
/// 画像: Image.asset(AppAssets.xxx) 用 → 'assets/...' フルパス
/// 音声: AssetSource(AppAssets.xxx) 用 → 'audio/...' (assets/を除いたパス)
class AppAssets {
  AppAssets._();

  // ── BGM (AssetSource paths) ──
  static const String bgmTitle   = 'audio/bgm/bgm_title.mp3';
  static const String bgmBattle  = 'audio/bgm/bgm_battle.mp3';   // CH0〜4
  static const String bgmBattle2 = 'audio/bgm/bgm_battle2.mp3';  // CH5〜9
  static const String bgmBattle3 = 'audio/bgm/bgm_battle3.mp3';  // CH10〜

  static String bgmBattleForChapter(int chapterId) {
    if (chapterId >= 10) return bgmBattle3;
    if (chapterId >= 5)  return bgmBattle2;
    return bgmBattle;
  }

  // ── SE (AssetSource paths) ──
  static const String seCorrect   = 'audio/se/se_correct.wav';
  static const String seIncorrect = 'audio/se/se_incorrect.mp3';
  static const String seClick     = 'audio/se/se_click.mp3';
  static const String seCombo     = 'audio/se/se_combo.wav';    // 合成音（短い）
  static const String seVictory   = 'audio/se/se_victory.wav';  // 合成音（短い）
  static const String seDefeat    = 'audio/se/se_defeat.mp3';

  // キャラクター
  static const String conkoNormal = 'assets/images/characters/conko_normal.png';
  static const String heroNormal = 'assets/images/characters/hero_normal.png';

  // 敵スプライト（CH0〜14）
  static String enemySprite(int chapterId) =>
      'assets/images/enemies/enemy_ch$chapterId.png';

  // バトル背景（CH0〜14 → bg_ch0〜bg_ch13にマッピング）
  static String battleBackground(int chapterId) {
    const Map<int, int> bgMap = {
      0: 0,   // 廃端末ルーム
      1: 1,   // 変数の野原
      2: 1,   // 演算子の工房（野原共用）
      3: 2,   // 分岐の迷宮
      4: 3,   // 繰り返しの塔
      5: 4,   // 配列の砂漠
      6: 5,   // メソッドの森
      7: 6,   // クラスの城
      8: 7,   // 継承の霊峰
      9: 8,   // 抽象の神殿
      10: 9,  // ポリモーフィズムの頂上
      11: 10, // 例外処理の廃坑
      12: 11, // コレクションの大市場
      13: 12, // ラムダの高原
      14: 13, // 最終決戦
      15: 13, // 裏ボス：デザインパターンの禁殿
      16: 13, // 裏ボス：ラムダの深淵
      17: 13, // 裏ボス：スレッド混沌体の巣窟
      18: 13, // 裏ボス：腐敗コードの城塞
      19: 13, // 裏ボス：虚無の皇帝 NULLUS-Ω
    };
    final bgIndex = bgMap[chapterId] ?? 0;
    return 'assets/images/backgrounds/bg_ch$bgIndex.png';
  }
}
