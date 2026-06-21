import 'package:flutter/material.dart';
import '../../domain/battle_state.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/pressable.dart';

class ChoiceButtons extends StatelessWidget {
  final BattleState battle;
  final void Function(int index) onChoiceSelected;
  final VoidCallback onNext;

  const ChoiceButtons({
    super.key,
    required this.battle,
    required this.onChoiceSelected,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final phase = battle.phase;
    final isAnswered = phase == BattlePhase.correct || phase == BattlePhase.incorrect;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          // 選択肢ボタン（2列グリッド）
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            childAspectRatio: 4.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(
              battle.currentQuestion.choices.length,
              (i) => _ChoiceButton(
                label: '${_label(i)}: ${battle.currentQuestion.choices[i]}',
                color: _buttonColor(i, phase, battle),
                onTap: isAnswered ? null : () => onChoiceSelected(i),
              ),
            ),
          ),
          // 回答後：「次へ」ボタン
          if (isAnswered) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                ),
                child: const Text('次へ →'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _label(int i) => ['A', 'B', 'C', 'D'][i];

  Color _buttonColor(int i, BattlePhase phase, BattleState battle) {
    if (phase == BattlePhase.correct || phase == BattlePhase.incorrect) {
      if (i == battle.currentQuestion.correctIndex) return AppColors.correctFlash;
      if (i == battle.selectedChoiceIndex) return AppColors.incorrectFlash;
    }
    return AppColors.surface;
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ChoiceButton({
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Colors.white, 0.12)!, color],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.buttonBorder.withOpacity(0.5)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
