import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen>
    with TickerProviderStateMixin {
  // ロゴのフェードイン・スライドアップ
  late AnimationController _logoController;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _logoSlide;

  // サブタイトルのフェードイン（ロゴより遅延）
  late AnimationController _subtitleController;
  late Animation<double> _subtitleOpacity;

  // 「ゲームスタート」ボタンのフェードイン
  late AnimationController _buttonController;
  late Animation<double> _buttonOpacity;

  // ボタンの点滅（繰り返し）
  late AnimationController _blinkController;
  late Animation<double> _blinkOpacity;

  // グローエフェクト（タイトルの光）
  late AnimationController _glowController;
  late Animation<double> _glowRadius;

  // パーティクル（浮かぶコード片）
  late AnimationController _particleController;

  @override
  void initState() {
    super.initState();

    // ① ロゴ：0.0s〜1.2s
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _logoOpacity = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );
    _logoSlide = Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );

    // ② サブタイトル：0.8s 遅延後
    _subtitleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _subtitleOpacity = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _subtitleController, curve: Curves.easeOut),
    );

    // ③ ボタン：1.6s 遅延後
    _buttonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _buttonOpacity = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _buttonController, curve: Curves.easeOut),
    );

    // ④ ボタン点滅（繰り返し）
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _blinkOpacity = Tween(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );

    // ⑤ グローエフェクト（繰り返し）
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _glowRadius = Tween(begin: 8.0, end: 24.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // ⑥ パーティクル（繰り返し）
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    // アニメーションを順番に開始
    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _subtitleController.forward();
    });
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) _buttonController.forward();
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _subtitleController.dispose();
    _buttonController.dispose();
    _blinkController.dispose();
    _glowController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── 背景レイヤー ──
          const _StarBackground(),
          _CodeParticles(controller: _particleController),

          // ── メインコンテンツ ──
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // グロー付きロゴ
                AnimatedBuilder(
                  animation: _glowController,
                  builder: (_, child) => DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: _glowRadius.value,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: child,
                  ),
                  child: FadeTransition(
                    opacity: _logoOpacity,
                    child: SlideTransition(
                      position: _logoSlide,
                      child: const _LogoWidget(),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // サブタイトル
                FadeTransition(
                  opacity: _subtitleOpacity,
                  child: const _SubtitleWidget(),
                ),

                const Spacer(flex: 3),

                // スタートボタン
                Center(
                  child: FadeTransition(
                    opacity: _buttonOpacity,
                    child: AnimatedBuilder(
                      animation: _blinkOpacity,
                      builder: (_, child) => Opacity(
                        opacity: _blinkOpacity.value,
                        child: child,
                      ),
                      child: _StartButton(
                        onTap: () {
                          AudioService.instance.playBgm(AppAssets.bgmTitle);
                          context.go('/map');
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // オプションボタン
                Center(
                  child: FadeTransition(
                    opacity: _buttonOpacity,
                    child: _OptionsButton(),
                  ),
                ),

                const Spacer(flex: 1),

                // コピーライト
                FadeTransition(
                  opacity: _buttonOpacity,
                  child: const Text(
                    '© 2026 A&B Genesis',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// ロゴウィジェット
// ─────────────────────────────────────────────────────────
class _LogoWidget extends StatelessWidget {
  const _LogoWidget();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // アイコン
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withOpacity(0.1),
            border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2),
          ),
          child: const Center(
            child: Text('⚔️', style: TextStyle(fontSize: 36)),
          ),
        ),
        const SizedBox(height: 20),
        // タイトル
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              AppColors.primary,
              Colors.white,
              AppColors.primary,
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: const Text(
            'ARCHITEKT',
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              letterSpacing: 8,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// サブタイトル
// ─────────────────────────────────────────────────────────
class _SubtitleWidget extends StatelessWidget {
  const _SubtitleWidget();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.primary.withOpacity(0.4)),
              bottom: BorderSide(color: AppColors.primary.withOpacity(0.4)),
            ),
          ),
          child: const Text(
            'バグの大地を統べろ',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '〜 Java学習クイズRPG 〜',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// スタートボタン
// ─────────────────────────────────────────────────────────
class _StartButton extends StatelessWidget {
  final VoidCallback onTap;
  const _StartButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withOpacity(0.8),
              AppColors.primary,
            ],
          ),
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.4),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '▶  GAME START',
              style: TextStyle(
                color: Colors.black,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// OPTIONSボタン
// ─────────────────────────────────────────────────────────
class _OptionsButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/settings'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.settings, color: AppColors.textSecondary, size: 16),
            SizedBox(width: 8),
            Text(
              'OPTIONS',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                letterSpacing: 2,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 背景：星
// ─────────────────────────────────────────────────────────
class _StarBackground extends StatelessWidget {
  const _StarBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _StarPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.5);
    final smallPaint = Paint()..color = Colors.white.withOpacity(0.2);
    const stars = [
      (0.08, 0.05, true),  (0.20, 0.12, false), (0.35, 0.07, true),
      (0.55, 0.03, false), (0.72, 0.09, true),  (0.90, 0.06, false),
      (0.15, 0.20, false), (0.45, 0.18, true),  (0.68, 0.25, false),
      (0.85, 0.17, true),  (0.05, 0.40, true),  (0.30, 0.38, false),
      (0.60, 0.42, true),  (0.80, 0.35, false), (0.95, 0.50, true),
      (0.12, 0.60, false), (0.40, 0.65, true),  (0.70, 0.58, false),
      (0.88, 0.70, true),  (0.25, 0.80, false), (0.50, 0.85, true),
      (0.75, 0.78, false), (0.92, 0.88, true),  (0.10, 0.92, false),
    ];
    for (final (x, y, big) in stars) {
      canvas.drawCircle(
        Offset(size.width * x, size.height * y),
        big ? 2.0 : 1.0,
        big ? paint : smallPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────
// コード片パーティクル（浮かびあがる）
// ─────────────────────────────────────────────────────────
class _CodeParticles extends StatelessWidget {
  final AnimationController controller;
  const _CodeParticles({required this.controller});

  static const _snippets = [
    'int x = 5;',
    'if (true)',
    'for (int i)',
    '.println()',
    'class{}',
    'new Object()',
    '== null',
    'return;',
    '// TODO',
    'String s',
    'catch(e)',
    '[]',
  ];

  static const _positions = [
    (0.05, 0.15, 0.0),
    (0.85, 0.25, 0.3),
    (0.15, 0.55, 0.6),
    (0.78, 0.60, 0.1),
    (0.92, 0.45, 0.8),
    (0.03, 0.75, 0.45),
    (0.70, 0.80, 0.2),
    (0.40, 0.10, 0.7),
    (0.55, 0.70, 0.55),
    (0.25, 0.88, 0.35),
    (0.62, 0.35, 0.65),
    (0.48, 0.92, 0.15),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        return Stack(
          children: List.generate(_snippets.length, (i) {
            final (x, y, phase) = _positions[i];
            // それぞれ異なる速度・位相で浮かぶ
            final t = (controller.value + phase) % 1.0;
            final floatY = y - t * 0.12;
            final opacity = (0.5 - (t - 0.5).abs()) * 0.3;

            return Positioned(
              left: size.width * x,
              top: size.height * floatY.clamp(0.0, 1.0),
              child: Opacity(
                opacity: opacity.clamp(0.0, 0.15),
                child: Text(
                  _snippets[i],
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
