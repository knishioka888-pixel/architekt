import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../../domain/battle_state.dart';

class EnemySprite extends StatefulWidget {
  final BattlePhase phase;
  final int enemyHp;
  final int enemyMaxHp;
  final String enemyEmoji;
  final int chapterId;
  final double scale;

  const EnemySprite({
    super.key,
    required this.phase,
    required this.enemyHp,
    required this.enemyMaxHp,
    required this.enemyEmoji,
    required this.chapterId,
    this.scale = 1.0,
  });

  @override
  State<EnemySprite> createState() => _EnemySpriteState();
}

class _EnemySpriteState extends State<EnemySprite>
    with TickerProviderStateMixin {
  late AnimationController _idleController;
  late AnimationController _entranceController;
  late Animation<double> _idleAnim;
  late Animation<double> _entranceScale;
  late Animation<double> _entranceFade;

  @override
  void initState() {
    super.initState();

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _idleAnim = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _idleController, curve: Curves.easeInOut),
    );

    // 登場アニメーション
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _entranceScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.elasticOut),
    );
    _entranceFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _entranceController.forward();
  }

  @override
  void didUpdateWidget(EnemySprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase == BattlePhase.correct &&
        oldWidget.phase != BattlePhase.correct) {
      _idleController.duration = const Duration(milliseconds: 80);
      _idleController.repeat(reverse: true);
      Future.delayed(const Duration(milliseconds: 480), () {
        if (mounted) {
          _idleController.duration = const Duration(milliseconds: 1800);
          _idleController.repeat(reverse: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hpRatio = widget.enemyHp / widget.enemyMaxHp;
    final auraColor = _auraColor(hpRatio);
    final spriteSize = 240.0 * widget.scale;

    return AnimatedBuilder(
      animation: Listenable.merge([_idleAnim, _entranceController]),
      builder: (_, __) {
        return FadeTransition(
          opacity: _entranceFade,
          child: ScaleTransition(
            scale: _entranceScale,
            child: Transform.translate(
              offset: Offset(0, _idleAnim.value),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 外側グロー
                  Container(
                    width: 300 * widget.scale,
                    height: 300 * widget.scale,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: auraColor.withOpacity(0.07),
                    ),
                  ),
                  // 内側オーラ
                  Container(
                    width: 265 * widget.scale,
                    height: 265 * widget.scale,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: auraColor.withOpacity(0.15),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSprite(spriteSize, hpRatio, auraColor),
                      _buildGroundShadow(spriteSize),
                    ],
                  ),
                  if (hpRatio < 0.3)
                    const Positioned(
                      bottom: 0,
                      child: Text('⚡', style: TextStyle(fontSize: 20)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSprite(double size, double hpRatio, Color auraColor) {
    Widget image = SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        AppAssets.enemySprite(widget.chapterId),
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => Text(
          widget.enemyEmoji,
          style: TextStyle(
            fontSize: 120 * widget.scale,
            shadows: [Shadow(color: auraColor.withOpacity(0.8), blurRadius: 20)],
          ),
        ),
      ),
    );

    // HP連動カラーフィルター：60%以下でオレンジ、30%以下で赤く染まる
    if (hpRatio < 0.6) {
      final tintColor = hpRatio < 0.3 ? Colors.red : Colors.orange;
      final opacity = hpRatio < 0.3 ? 0.45 : 0.25;
      image = ColorFiltered(
        colorFilter: ColorFilter.mode(
          tintColor.withOpacity(opacity),
          BlendMode.srcATop,
        ),
        child: image,
      );
    }

    // ドロップシャドウ＋グロー
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: auraColor.withOpacity(0.55),
            blurRadius: 28,
            spreadRadius: 4,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: image,
    );
  }

  // 接地影：敵が「立っている」感を出す楕円シャドウ
  Widget _buildGroundShadow(double spriteSize) {
    return Container(
      width: spriteSize * 0.65,
      height: spriteSize * 0.1,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        gradient: RadialGradient(
          colors: [
            Colors.black.withOpacity(0.55),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Color _auraColor(double hpRatio) {
    if (hpRatio > 0.6) return AppColors.hpRed;
    if (hpRatio > 0.3) return Colors.orange;
    return Colors.purple;
  }
}
