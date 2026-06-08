import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/services/save_service.dart';
import '../../../core/services/achievement_service.dart';
import '../../../features/battle/presentation/battle_notifier.dart';
import '../../../features/battle/domain/battle_state.dart';
import '../../../features/world_map/domain/progress_state.dart';
import '../../../features/java_note/domain/java_note_state.dart';
import '../../../shared/providers/player_provider.dart';

class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key});

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;

  String _rank = '';
  int _score = 0;
  String _bestRank = '';
  int _bestScore = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final battle = ref.read(battleProvider);
      if (battle.phase == BattlePhase.victory) {
        await ref.read(progressProvider.notifier).clearChapter(battle.chapterId);
        await ref.read(playerProvider.notifier).gainExpFromBattle(
          comboCount: battle.comboCount,
        );
        final conceptIds = battle.originalQuestions.map((q) => q.concept).toList();
        await ref.read(playerProvider.notifier).learnConcepts(conceptIds);
        final concepts = battle.originalQuestions.map((q) => LearnedConcept(
          id: q.concept,
          name: q.concept,
          chapterId: battle.chapterId,
          chapterTitle: battle.chapterTitle,
          explanation: q.explanation,
        )).toList();
        ref.read(javaNoteProvider.notifier).addConceptsFromBattle(concepts);

        // ランク・スコア計算と保存
        final uniqueCorrect = battle.solvedQuestionIds.length;
        final score = RankService.calcScore(
          uniqueCorrect: uniqueCorrect,
          presentedCount: battle.presentedCount,
          maxCombo: battle.maxCombo,
          totalRemainingSeconds: battle.totalRemainingSeconds,
          timerSecondsPerQuestion: GameSettings.timerSeconds,
          isHardMode: battle.isHardMode,
        );
        final rank = RankService.scoreToRank(score);
        await SaveService.saveBestRank(battle.chapterId, rank);
        await SaveService.saveBestScore(battle.chapterId, score);

        final isPerfect = uniqueCorrect == battle.presentedCount;
        final newAchievements = await AchievementService.checkAndUnlock(
          isVictory: true,
          isPerfect: isPerfect,
          maxCombo: battle.maxCombo,
          playerHp: battle.playerHp,
          playerMaxHp: battle.playerMaxHp,
          isHardMode: battle.isHardMode,
          score: score,
          chapterId: battle.chapterId,
        );

        if (mounted) {
          setState(() {
            _rank = rank;
            _score = score;
            _bestRank = SaveService.loadBestRank(battle.chapterId);
            _bestScore = SaveService.loadBestScore(battle.chapterId);
          });

          // 実績ポップアップ
          if (newAchievements.isNotEmpty) {
            await Future.delayed(const Duration(milliseconds: 1000));
            if (mounted) _showAchievementPopup(newAchievements);
          }
        }
      }
    });
  }

  void _showAchievementPopup(List<Achievement> achievements) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🏆 実績解除！',
                  style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...achievements.map((a) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Text(a.icon, style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.title,
                                  style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold)),
                              Text(a.description,
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK',
                    style: TextStyle(color: AppColors.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final battle = ref.watch(battleProvider);
    final isVictory = battle.phase == BattlePhase.victory;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fadeIn,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                Text(
                  isVictory ? '🎉 VICTORY!' : '💀 DEFEAT...',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: isVictory ? AppColors.gold : AppColors.hpRed,
                  ),
                ),
                if (battle.isHardMode)
                  const Text('【HARD MODE】',
                      style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  isVictory ? 'バグを撃退した！' : 'バグに飲み込まれた…',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                ),

                const SizedBox(height: 20),

                // ランク・スコアカード（勝利時のみ）
                if (isVictory && _rank.isNotEmpty)
                  _RankCard(
                    rank: _rank,
                    score: _score,
                    bestRank: _bestRank,
                    bestScore: _bestScore,
                  ),

                if (isVictory && _rank.isNotEmpty) const SizedBox(height: 16),

                _StatsCard(
                  isVictory: isVictory,
                  comboMax: battle.maxCombo,
                  totalCorrect: battle.solvedQuestionIds.length,
                  totalQuestions: battle.presentedCount,
                  playerHpLeft: battle.playerHp,
                  playerHpMax: battle.playerMaxHp,
                ),

                const SizedBox(height: 16),
                _LearnedConceptsCard(battle: battle),

                const Spacer(),

                Column(
                  children: [
                    if (!isVictory)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            AudioService.instance.playBgm(
                                AppAssets.bgmBattleForChapter(battle.chapterId));
                            context.go('/battle/${battle.chapterId}');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.hpRed.withOpacity(0.8),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('もう一度挑戦する'),
                        ),
                      ),
                    if (!isVictory) const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          AudioService.instance.playBgm(AppAssets.bgmTitle);
                          if (isVictory) {
                            context.go('/story/${battle.chapterId}/clear');
                          } else {
                            context.go('/map');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isVictory
                              ? AppColors.primary
                              : AppColors.surface,
                          foregroundColor: isVictory
                              ? Colors.black
                              : AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('マップへ戻る'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── ランクカード ─────────────────────────────────────────
class _RankCard extends StatelessWidget {
  final String rank;
  final int score;
  final String bestRank;
  final int bestScore;

  const _RankCard({
    required this.rank,
    required this.score,
    required this.bestRank,
    required this.bestScore,
  });

  @override
  Widget build(BuildContext context) {
    final rankColor = RankService.rankColor(rank);
    final isNewBest = score >= bestScore;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rankColor.withOpacity(0.6), width: 2),
        boxShadow: [
          BoxShadow(color: rankColor.withOpacity(0.2), blurRadius: 12),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              Text(rank,
                  style: TextStyle(
                      color: rankColor,
                      fontSize: 48,
                      fontWeight: FontWeight.bold)),
              Text(RankService.rankLabel(rank),
                  style: TextStyle(color: rankColor, fontSize: 11)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SCORE  $score',
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              if (isNewBest)
                const Text('★ NEW BEST!',
                    style: TextStyle(color: AppColors.gold, fontSize: 12))
              else
                Text('BEST  $bestScore',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── スタッツカード ───────────────────────────────────────
class _StatsCard extends StatelessWidget {
  final bool isVictory;
  final int comboMax;
  final int totalCorrect;
  final int totalQuestions;
  final int playerHpLeft;
  final int playerHpMax;

  const _StatsCard({
    required this.isVictory,
    required this.comboMax,
    required this.totalCorrect,
    required this.totalQuestions,
    required this.playerHpLeft,
    required this.playerHpMax,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.buttonBorder.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            label: 'MAX COMBO',
            value: '$comboMax',
            color: AppColors.gold,
            icon: '⚡',
          ),
          _StatItem(
            label: '正解数',
            value: '$totalCorrect / $totalQuestions',
            color: AppColors.correctFlash,
            icon: '✅',
          ),
          _StatItem(
            label: '残りHP',
            value: '$playerHpLeft / $playerHpMax',
            color: AppColors.hpGreen,
            icon: '❤️',
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final String icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 10)),
      ],
    );
  }
}

class _LearnedConceptsCard extends StatelessWidget {
  final dynamic battle;
  const _LearnedConceptsCard({required this.battle});

  @override
  Widget build(BuildContext context) {
    final concepts = battle.originalQuestions
        .map<String>((q) => q.concept as String)
        .toSet()
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accent.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('📓 今回学んだこと',
              style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: concepts
                .map((c) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.accent.withOpacity(0.4)),
                      ),
                      child: Text(c,
                          style: const TextStyle(
                              color: AppColors.accent, fontSize: 11)),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}
