import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/save_service.dart';

/// 無限塔の記録一覧パネル。
///
/// [currentRunCombo] を渡すと「今回のラン」の最高コンボを自己ベストと比較し、
/// 更新していれば NEW RECORD を表示する。渡さない場合は自己ベストのみ表示する。
class TowerRecordsCard extends StatelessWidget {
  final int? currentRunCombo;
  const TowerRecordsCard({super.key, this.currentRunCombo});

  @override
  Widget build(BuildContext context) {
    final bestFloor = SaveService.loadTowerBestFloor();
    final bestNoMissFloor = SaveService.loadTowerBestNoMissFloor();
    final bestCombo = SaveService.loadTowerBestCombo();
    final bossDefeats = SaveService.loadTowerBossDefeats();
    final totalRuns = SaveService.loadTowerTotalRuns();

    final runCombo = currentRunCombo;
    final isComboRecord =
        runCombo != null && runCombo > 0 && runCombo >= bestCombo;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '◆ 塔の記録',
            style: TextStyle(
              color: Colors.purple,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          _RecordRow(label: '最高到達階', value: '$bestFloor 階'),
          _RecordRow(label: 'ノーミス最高到達階', value: '$bestNoMissFloor 階'),
          if (runCombo != null)
            _RecordRow(
              label: '最高コンボ',
              value: isComboRecord
                  ? '$runCombo 🎉NEW RECORD!'
                  : '$runCombo（ベスト: $bestCombo）',
              valueColor: isComboRecord ? AppColors.gold : null,
            )
          else
            _RecordRow(label: '自己ベスト最高コンボ', value: '$bestCombo'),
          _RecordRow(label: '累計ボス撃破数', value: '$bossDefeats 体'),
          _RecordRow(label: '挑戦回数', value: '$totalRuns 回'),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _RecordRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
