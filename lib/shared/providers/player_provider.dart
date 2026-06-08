import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/player.dart';
import '../../core/services/save_service.dart';
import '../../core/constants/app_constants.dart';

class PlayerNotifier extends Notifier<Player> {
  @override
  Player build() => SaveService.loadPlayer();

  /// バトル勝利時にEXP・SPを付与し、レベルアップ判定を行う
  Future<void> gainExpFromBattle({required int comboCount}) async {
    final gained = AppConstants.expPerWin + comboCount * AppConstants.expPerCombo;
    final spGained = AppConstants.spPerWin;

    var newExp = state.exp + gained;
    var newLevel = state.level;
    var newExpNext = state.expToNextLevel;
    var newMaxHp = state.maxHp;

    // レベルアップ判定（複数回UP対応）
    while (newExp >= newExpNext) {
      newExp -= newExpNext;
      newLevel++;
      newExpNext = (newExpNext * 1.2).toInt();
      newMaxHp += 10; // HPも成長
    }

    final newSp = (state.sp + spGained).clamp(0, state.maxSp);

    final updated = state.copyWith(
      level: newLevel,
      exp: newExp,
      expToNextLevel: newExpNext,
      sp: newSp,
    );

    // maxHp は copyWith が対応していないため直接生成
    final withHp = Player(
      hp: newMaxHp,
      maxHp: newMaxHp,
      sp: updated.sp,
      maxSp: updated.maxSp,
      level: updated.level,
      exp: updated.exp,
      expToNextLevel: updated.expToNextLevel,
      learnedConcepts: updated.learnedConcepts,
      equippedSkills: updated.equippedSkills,
    );

    state = withHp;
    await SaveService.savePlayer(state);
  }

  /// 習得概念を追加（重複は無視）
  Future<void> learnConcepts(List<String> concepts) async {
    final updated = {...state.learnedConcepts, ...concepts}.toList();
    state = state.copyWith(learnedConcepts: updated);
    await SaveService.savePlayer(state);
  }

  /// 装備スキルリストを更新
  Future<void> updateEquippedSkills(List<String> skills) async {
    state = state.copyWith(equippedSkills: skills);
    await SaveService.savePlayer(state);
  }
}

final playerProvider = NotifierProvider<PlayerNotifier, Player>(PlayerNotifier.new);
