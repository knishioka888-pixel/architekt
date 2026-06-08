import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/achievement_service.dart';
import '../../../core/services/save_service.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final unlocked = SaveService.loadUnlockedAchievements();
    final total = AchievementService.all.length;
    final count = unlocked.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ヘッダー
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back_ios,
                        color: AppColors.textPrimary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text('🏆 実績',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text('$count / $total',
                      style: const TextStyle(
                          color: AppColors.gold, fontSize: 14)),
                ],
              ),
            ),

            // 進捗バー
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: total > 0 ? count / total : 0,
                  backgroundColor: AppColors.surface,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.gold),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 実績一覧
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: AchievementService.all.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final a = AchievementService.all[i];
                  final isUnlocked = unlocked.contains(a.id);
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? AppColors.surface
                          : Colors.black.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isUnlocked
                            ? AppColors.gold.withOpacity(0.5)
                            : Colors.white10,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          isUnlocked ? a.icon : '🔒',
                          style: TextStyle(
                              fontSize: 28,
                              color: isUnlocked ? null : Colors.white24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUnlocked ? a.title : '???',
                                style: TextStyle(
                                  color: isUnlocked
                                      ? AppColors.gold
                                      : Colors.white24,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isUnlocked ? a.description : '条件を満たすと解除',
                                style: TextStyle(
                                  color: isUnlocked
                                      ? AppColors.textSecondary
                                      : Colors.white24,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isUnlocked)
                          const Icon(Icons.check_circle,
                              color: AppColors.gold, size: 20),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
