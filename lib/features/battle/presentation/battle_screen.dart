import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'battle_notifier.dart';
import '../domain/battle_state.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';
import 'widgets/hp_bar.dart';
import 'widgets/quiz_panel.dart';
import 'widgets/choice_buttons.dart';
import 'widgets/sort_panel.dart';
import 'widgets/conko_dialog.dart';
import 'widgets/enemy_sprite.dart';
import 'widgets/damage_float.dart';
import 'widgets/screen_flash.dart';
import 'widgets/combo_banner.dart';
import 'widgets/explanation_panel.dart';
import '../../../../shared/models/quiz.dart';

class BattleScreen extends ConsumerStatefulWidget {
  final int chapterId;
  const BattleScreen({super.key, required this.chapterId});

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  // 演出フラグ
  bool _showDamageFloat = false;
  bool _showPlayerDamage = false;
  bool _showFlash = false;
  bool _showCombo = false;
  Color _flashColor = AppColors.correctFlash;
  String _damageText = '';
  BattlePhase _prevPhase = BattlePhase.ready;

  @override
  void initState() {
    super.initState();
    // 前回のバトル状態をリセットしてから読み込む
    ref.read(battleProvider.notifier).reset();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(battleProvider.notifier).loadAndStart(widget.chapterId);
      AudioService.instance.playBgm(AppAssets.bgmBattleForChapter(widget.chapterId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final battle = ref.watch(battleProvider);

    // 勝利・敗北フェーズへの遷移のみ検知して結果画面へ（毎buildで発火しないようlistenで管理）
    ref.listen<BattleState>(battleProvider, (previous, next) {
      if ((next.phase == BattlePhase.victory || next.phase == BattlePhase.defeat) &&
          previous?.phase != next.phase) {
        AudioService.instance.stopBgm();
        if (next.phase == BattlePhase.victory) {
          AudioService.instance.playSe(AppAssets.seVictory);
        } else {
          AudioService.instance.playSe(AppAssets.seDefeat);
        }
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) context.go('/result');
        });
      }
    });

    // フェーズ変化を検知して演出トリガー
    if (battle.phase != _prevPhase) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _triggerEffects(battle));
      _prevPhase = battle.phase;
    }

    // ロード中（readyフェーズ）はローディング表示
    if (battle.phase == BattlePhase.ready) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // スクリーンサイズに応じてスケール
    // 幅・高さ両方を考慮して、レイアウトが崩れない最大値に抑える
    final screenSize = MediaQuery.of(context).size;
    final scaleByWidth = screenSize.width / 400;
    final scaleByHeight = screenSize.height / 600;
    final uiScale = scaleByWidth.clamp(1.0, scaleByHeight.clamp(1.0, 2.0));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // ── バトル背景画像 ──
            Positioned.fill(
              child: Image.asset(
                AppAssets.battleBackground(battle.chapterId),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            // 背景を暗くして文字を読みやすく
            Positioned.fill(
              child: Container(color: Colors.black.withOpacity(0.55)),
            ),

            // ── メインレイアウト ──
            Column(
              children: [
                // 敵情報＋HP
                _EnemyInfoBar(battle: battle),

                // 敵スプライト
                SizedBox(
                  height: 300 * uiScale,
                  child: Center(
                    child: EnemySprite(
                      phase: battle.phase,
                      enemyHp: battle.enemyHp,
                      enemyMaxHp: battle.enemyMaxHp,
                      enemyEmoji: battle.enemyEmoji,
                      chapterId: battle.chapterId,
                      scale: uiScale,
                    ),
                  ),
                ),

                // 問題文・選択肢・プレイヤー情報（スクロール可）
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // 問題文
                        QuizPanel(quiz: battle.currentQuestion),

                        // 解説パネル（正解/不正解後のみ表示）
                        if (battle.phase == BattlePhase.correct ||
                            battle.phase == BattlePhase.incorrect)
                          ExplanationPanel(
                            quiz: battle.currentQuestion,
                            isCorrect: battle.phase == BattlePhase.correct,
                          ),

                        // 選択肢（タイプ別）
                        _buildAnswerWidget(context, battle, ref),

                        // プレイヤー情報
                        _PlayerInfoBar(battle: battle, scale: uiScale),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── オーバーレイ演出 ──

            // 画面フラッシュ
            if (_showFlash)
              ScreenFlash(
                color: _flashColor,
                onComplete: () => setState(() => _showFlash = false),
              ),

            // 敵へのダメージ数値
            if (_showDamageFloat)
              Positioned(
                top: 180,
                left: 0,
                right: 0,
                child: Center(
                  child: DamageFloat(
                    text: _damageText,
                    color: AppColors.correctFlash,
                    onComplete: () => setState(() => _showDamageFloat = false),
                  ),
                ),
              ),

            // プレイヤーへのダメージ数値
            if (_showPlayerDamage)
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: DamageFloat(
                    text: 'MISS! -${AppConstants.incorrectDamage} HP',
                    color: AppColors.hpRed,
                    onComplete: () => setState(() => _showPlayerDamage = false),
                  ),
                ),
              ),

            // コンボバナー
            if (_showCombo)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child: Center(
                  child: ComboBanner(
                    comboCount: battle.comboCount,
                    onComplete: () => setState(() => _showCombo = false),
                  ),
                ),
              ),

            // 勝利/敗北オーバーレイ
            if (battle.phase == BattlePhase.victory ||
                battle.phase == BattlePhase.defeat)
              _EndOverlay(phase: battle.phase),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerWidget(BuildContext context, BattleState battle, WidgetRef ref) {
    if (battle.currentQuestion.type == QuizType.sortC) {
      return SortPanel(
        quiz: battle.currentQuestion,
        phase: battle.phase,
        onSortSubmitted: (order) =>
            ref.read(battleProvider.notifier).answerSort(order),
        onNext: () => ref.read(battleProvider.notifier).nextQuestion(),
      );
    }
    return ChoiceButtons(
      battle: battle,
      onChoiceSelected: (i) =>
          ref.read(battleProvider.notifier).answerQuestion(i),
      onNext: () => ref.read(battleProvider.notifier).nextQuestion(),
    );
  }

  void _triggerEffects(BattleState battle) {
    if (!mounted) return;
    setState(() {
      if (battle.phase == BattlePhase.correct) {
        final isCritical =
            battle.timerSeconds >= AppConstants.criticalTimerThreshold;
        final dmg = isCritical
            ? (AppConstants.correctDamage * AppConstants.criticalMultiplier)
                .toInt()
            : AppConstants.correctDamage;
        _damageText =
            isCritical ? '-$dmg CRITICAL!!' : '-$dmg DAMAGE!';
        _showDamageFloat = true;
        _showFlash = true;
        _flashColor = AppColors.correctFlash;
        if (battle.comboCount >= AppConstants.comboThreshold) {
          _showCombo = true;
          AudioService.instance.playSe(AppAssets.seCombo);
        } else {
          AudioService.instance.playSe(AppAssets.seCorrect);
        }
      } else if (battle.phase == BattlePhase.incorrect) {
        _showPlayerDamage = true;
        _showFlash = true;
        _flashColor = AppColors.incorrectFlash;
        AudioService.instance.playSe(AppAssets.seIncorrect);
      }
    });
  }
}

/// 敵HP・名前バー
class _EnemyInfoBar extends StatelessWidget {
  final BattleState battle;
  const _EnemyInfoBar({required this.battle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                battle.enemyName,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                'HP ${battle.enemyHp}/${battle.enemyMaxHp}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          HpBar(
            current: battle.enemyHp,
            max: battle.enemyMaxHp,
            color: AppColors.hpRed,
          ),
        ],
      ),
    );
  }
}

/// プレイヤーHP・コン子・タイマー
class _PlayerInfoBar extends StatelessWidget {
  final BattleState battle;
  final double scale;
  const _PlayerInfoBar({required this.battle, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.surface, width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'YOU HP:',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: HpBar(
                  current: battle.playerHp,
                  max: battle.playerMaxHp,
                  color: battle.playerHpRatio < 0.3
                      ? AppColors.hpRed
                      : AppColors.hpGreen,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${battle.playerHp}/${battle.playerMaxHp}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: ConkoDialog(message: battle.conkoMessage, scale: scale)),
              _TimerBadge(seconds: battle.timerSeconds),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerBadge extends StatelessWidget {
  final int seconds;
  const _TimerBadge({required this.seconds});

  @override
  Widget build(BuildContext context) {
    final isUrgent = seconds <= 5;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isUrgent
            ? AppColors.hpRed.withOpacity(0.2)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isUrgent ? AppColors.hpRed : AppColors.buttonBorder.withOpacity(0.4),
        ),
      ),
      child: Text(
        '⏱ $seconds',
        style: TextStyle(
          color: isUrgent ? AppColors.hpRed : AppColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 勝利/敗北オーバーレイ
class _EndOverlay extends StatelessWidget {
  final BattlePhase phase;
  const _EndOverlay({required this.phase});

  @override
  Widget build(BuildContext context) {
    final isVictory = phase == BattlePhase.victory;
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isVictory ? '🎉 VICTORY!' : '💀 DEFEAT...',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: isVictory ? AppColors.gold : AppColors.hpRed,
                shadows: const [Shadow(blurRadius: 20, color: Colors.black)],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isVictory ? 'バグを撃退した！' : 'バグに飲み込まれた…',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
