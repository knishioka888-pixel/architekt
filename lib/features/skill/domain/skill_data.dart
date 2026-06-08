import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/providers/player_provider.dart';

/// スキル定義
class SkillDef {
  final String id;
  final String name;
  final String requiredConcept; // 解放に必要な習得概念
  final String effectDescription;
  final String emoji;
  final int spCost;

  const SkillDef({
    required this.id,
    required this.name,
    required this.requiredConcept,
    required this.effectDescription,
    required this.emoji,
    required this.spCost,
  });
}

/// ゲームデザインv2に基づくスキル一覧
const allSkills = [
  SkillDef(
    id: 'shield_type',
    name: '型宣言の盾',
    requiredConcept: 'int型',
    effectDescription: '次の不正解の被ダメージを 50% カット',
    emoji: '🛡️',
    spCost: 10,
  ),
  SkillDef(
    id: 'eye_condition',
    name: '条件の眼',
    requiredConcept: 'if-else文',
    effectDescription: '次の問題の選択肢を 1 つ消去',
    emoji: '👁️',
    spCost: 12,
  ),
  SkillDef(
    id: 'loop_break',
    name: 'ループブレイク',
    requiredConcept: 'break文',
    effectDescription: '1 ターンスキップして敵に継続ダメージ',
    emoji: '⚡',
    spCost: 15,
  ),
  SkillDef(
    id: 'method_summon',
    name: 'メソッド召喚',
    requiredConcept: 'メソッドの定義と呼び出し',
    effectDescription: 'コン子が追加ヒントを 1 回提供',
    emoji: '📜',
    spCost: 10,
  ),
  SkillDef(
    id: 'inherit_armor',
    name: '継承の鎧',
    requiredConcept: 'メソッドのオーバーロード',
    effectDescription: 'HP を最大値の 20% 回復',
    emoji: '🏰',
    spCost: 20,
  ),
  SkillDef(
    id: 'exception_catch',
    name: '例外捕捉',
    requiredConcept: 'ArrayIndexOutOfBoundsException',
    effectDescription: '次の不正解で HP を失わない（1 回限り）',
    emoji: '🪤',
    spCost: 15,
  ),
];

/// スキル画面用 Notifier（装備スロット管理）
class SkillNotifier extends Notifier<List<String>> {
  static const _maxEquipped = 3;

  @override
  List<String> build() {
    // playerProvider から装備スキルを読み込む
    return ref.watch(playerProvider).equippedSkills;
  }

  bool isEquipped(String skillId) => state.contains(skillId);

  Future<void> toggleEquip(String skillId) async {
    if (state.contains(skillId)) {
      // 外す
      final newList = state.where((id) => id != skillId).toList();
      state = newList;
    } else {
      // 装備（最大3つ制限）
      if (state.length >= _maxEquipped) return;
      state = [...state, skillId];
    }
    await ref.read(playerProvider.notifier).updateEquippedSkills(state);
  }

  bool canEquipMore() => state.length < _maxEquipped;
}

final skillProvider = NotifierProvider<SkillNotifier, List<String>>(SkillNotifier.new);
