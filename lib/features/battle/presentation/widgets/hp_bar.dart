import 'package:flutter/material.dart';

/// HP/敵HP共通のゲージバー。
///
/// 値の変化をグラデーション付きでなめらかにアニメーションし、
/// 残量がわずかになると赤く明滅して警告する。
class HpBar extends StatefulWidget {
  final int current;
  final int max;
  final Color color;

  const HpBar({
    super.key,
    required this.current,
    required this.max,
    required this.color,
  });

  @override
  State<HpBar> createState() => _HpBarState();
}

class _HpBarState extends State<HpBar> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  double _previousRatio = 0;

  double _ratioOf(int current, int max) =>
      max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;

  @override
  void initState() {
    super.initState();
    _previousRatio = _ratioOf(widget.current, widget.max);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant HpBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _previousRatio = _ratioOf(oldWidget.current, oldWidget.max);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _ratioOf(widget.current, widget.max);
    final isLow = ratio > 0 && ratio <= 0.25;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glow = isLow ? _pulseController.value : 0.0;
        return Container(
          height: 12,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isLow
                  ? Color.lerp(const Color(0xFF5A0000), Colors.redAccent, glow)!
                  : Colors.black54,
              width: isLow ? 1.5 : 1,
            ),
            boxShadow: isLow
                ? [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.25 + glow * 0.35),
                      blurRadius: 4 + glow * 6,
                      spreadRadius: glow,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: _previousRatio, end: ratio),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          builder: (_, value, __) => FractionallySizedBox(
            widthFactor: value,
            alignment: Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(widget.color, Colors.white, 0.4)!,
                    widget.color,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
