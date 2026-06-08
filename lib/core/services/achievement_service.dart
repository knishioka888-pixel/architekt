import 'save_service.dart';

class Achievement {
  final String id;
  final String icon;
  final String title;
  final String description;

  const Achievement({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
  });
}

class AchievementService {
  static const List<Achievement> all = [
    Achievement(id: 'first_victory',   icon: '⚔️',  title: '初陣',         description: '初めてバトルに勝利した'),
    Achievement(id: 'perfect_clear',   icon: '💯',  title: 'パーフェクト',  description: '全問正解でバトル勝利'),
    Achievement(id: 'combo_5',         icon: '🔥',  title: 'コンボマスター', description: '5連続コンボを達成'),
    Achievement(id: 'combo_10',        icon: '⚡',  title: 'コンボレジェンド', description: '10連続コンボを達成'),
    Achievement(id: 'rank_s',          icon: '🏅',  title: 'Sランク獲得',  description: '1つのチャプターでSランクを取得'),
    Achievement(id: 'all_s_rank',      icon: '👑',  title: '完全制覇',     description: '全15チャプターでSランク'),
    Achievement(id: 'hard_victory',    icon: '💀',  title: '鬼の挑戦者',   description: 'ハードモードでバトル勝利'),
    Achievement(id: 'hard_perfect',    icon: '🔱',  title: '鬼の完全制覇', description: 'ハードモードで全問正解'),
    Achievement(id: 'no_damage',       icon: '🛡️',  title: 'ノーダメージ', description: 'HPを1点も失わずに勝利'),
    Achievement(id: 'all_chapters',    icon: '🗺️',  title: '世界の修復者', description: '全15チャプタークリア'),
    Achievement(id: 'score_100',       icon: '🌟',  title: 'スコア100',   description: '1バトルでスコア100点を獲得'),
  ];

  static Achievement? findById(String id) {
    try { return all.firstWhere((a) => a.id == id); } catch (_) { return null; }
  }

  /// バトル結果から解放される実績を返す
  static Future<List<Achievement>> checkAndUnlock({
    required bool isVictory,
    required bool isPerfect,
    required int maxCombo,
    required int playerHp,
    required int playerMaxHp,
    required bool isHardMode,
    required int score,
    required int chapterId,
  }) async {
    final unlocked = <Achievement>[];

    Future<void> tryUnlock(String id) async {
      if (!SaveService.isAchievementUnlocked(id)) {
        final a = findById(id);
        if (a != null) {
          await SaveService.unlockAchievement(id);
          unlocked.add(a);
        }
      }
    }

    if (isVictory) {
      await tryUnlock('first_victory');
      if (isPerfect)                   await tryUnlock('perfect_clear');
      if (maxCombo >= 5)               await tryUnlock('combo_5');
      if (maxCombo >= 10)              await tryUnlock('combo_10');
      if (playerHp == playerMaxHp)     await tryUnlock('no_damage');
      if (isHardMode)                  await tryUnlock('hard_victory');
      if (isHardMode && isPerfect)     await tryUnlock('hard_perfect');
      if (score >= 100)                await tryUnlock('score_100');

      // Sランク確認
      final rank = SaveService.loadBestRank(chapterId);
      if (rank == 'S')                 await tryUnlock('rank_s');

      // 全チャプタークリア確認
      final allSRank = List.generate(15, (i) => SaveService.loadBestRank(i) == 'S').every((v) => v);
      if (allSRank)                    await tryUnlock('all_s_rank');
    }

    return unlocked;
  }
}
