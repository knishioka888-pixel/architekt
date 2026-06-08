import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/providers/player_provider.dart';
import '../domain/skill_data.dart';

class SkillScreen extends ConsumerWidget {
  const SkillScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final equipped = ref.watch(skillProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.go('/map'),
        ),
        title: const Text(
          '⚔️ スキル',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'SP: ${player.sp} / ${player.maxSp}',
                style: const TextStyle(
                  color: AppColors.spBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 使い方ガイド
          const _HowToUseGuide(),

          // 装備スロット表示
          _EquipSlotBar(equipped: equipped),

          // スキル一覧
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: allSkills.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final skill = allSkills[index];
                final isUnlocked = player.learnedConcepts.contains(skill.requiredConcept);
                final isEquipped = equipped.contains(skill.id);
                final canEquip = ref.read(skillProvider.notifier).canEquipMore();

                return _SkillCard(
                  skill: skill,
                  isUnlocked: isUnlocked,
                  isEquipped: isEquipped,
                  canEquipMore: canEquip,
                  onTap: isUnlocked
                      ? () => ref.read(skillProvider.notifier).toggleEquip(skill.id)
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 使い方ガイド
class _HowToUseGuide extends StatefulWidget {
  const _HowToUseGuide();

  @override
  State<_HowToUseGuide> createState() => _HowToUseGuideState();
}

class _HowToUseGuideState extends State<_HowToUseGuide> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: AppColors.accent.withOpacity(0.08),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('💡 ', style: TextStyle(fontSize: 14)),
                const Text(
                  'スキルの使い方',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.accent,
                  size: 18,
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 8),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 8),
              _GuideRow(icon: '1️⃣', text: 'バトルに勝利・概念を習得すると対応スキルが解放されます'),
              _GuideRow(icon: '2️⃣', text: '下の一覧からスキルをタップして最大3つまで「装備」できます'),
              _GuideRow(icon: '3️⃣', text: 'バトル中にSP（スキルポイント）を消費してスキルを発動します'),
              _GuideRow(icon: '⚡', text: 'SPはバトル勝利・コンボボーナスで獲得できます'),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '例）「型宣言の盾」を装備してバトル中に発動 → SP10消費 → 次の不正解ダメージ50%カット',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  final String icon;
  final String text;
  const _GuideRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 装備スロットバー（上部）
class _EquipSlotBar extends StatelessWidget {
  final List<String> equipped;

  const _EquipSlotBar({required this.equipped});

  @override
  Widget build(BuildContext context) {
    const maxSlots = 3;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.primary.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          const Text(
            '装備中 ',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          Text(
            '${equipped.length}/$maxSlots',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 12),
          ...List.generate(maxSlots, (i) {
            if (i < equipped.length) {
              final skill = allSkills.firstWhere(
                (s) => s.id == equipped[i],
                orElse: () => allSkills.first,
              );
              return _SlotChip(emoji: skill.emoji, name: skill.name);
            }
            return _SlotChip(emoji: '＋', name: '空きスロット', isEmpty: true);
          }),
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  final String emoji;
  final String name;
  final bool isEmpty;

  const _SlotChip({
    required this.emoji,
    required this.name,
    this.isEmpty = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isEmpty
            ? AppColors.background
            : AppColors.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isEmpty
              ? AppColors.textSecondary.withOpacity(0.3)
              : AppColors.primary.withOpacity(0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Text(
            name,
            style: TextStyle(
              color: isEmpty ? AppColors.textSecondary : AppColors.primary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// スキルカード1枚
class _SkillCard extends StatelessWidget {
  final SkillDef skill;
  final bool isUnlocked;
  final bool isEquipped;
  final bool canEquipMore;
  final VoidCallback? onTap;

  const _SkillCard({
    required this.skill,
    required this.isUnlocked,
    required this.isEquipped,
    required this.canEquipMore,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isEquipped
        ? AppColors.gold
        : isUnlocked
            ? AppColors.primary.withOpacity(0.4)
            : AppColors.textSecondary.withOpacity(0.2);

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: isUnlocked ? 1.0 : 0.45,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isEquipped
                ? AppColors.gold.withOpacity(0.07)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              // アイコン
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? AppColors.primary.withOpacity(0.1)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    isUnlocked ? skill.emoji : '🔒',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // 情報
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          skill.name,
                          style: TextStyle(
                            color: isUnlocked
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isEquipped) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              '装備中',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      skill.effectDescription,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          isUnlocked
                              ? '解放済 ✓  ${skill.requiredConcept}'
                              : '🔒 ${skill.requiredConcept} を習得で解放',
                          style: TextStyle(
                            color: isUnlocked
                                ? AppColors.textSecondary
                                : AppColors.hpRed.withOpacity(0.7),
                            fontSize: 10,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'SP ${skill.spCost}',
                          style: const TextStyle(
                            color: AppColors.spBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 装備ボタン
              if (isUnlocked) ...[
                const SizedBox(width: 10),
                Icon(
                  isEquipped ? Icons.check_circle : Icons.add_circle_outline,
                  color: isEquipped
                      ? AppColors.gold
                      : canEquipMore || isEquipped
                          ? AppColors.primary
                          : AppColors.textSecondary.withOpacity(0.4),
                  size: 28,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
