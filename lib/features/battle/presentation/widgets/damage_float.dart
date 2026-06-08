import 'package:flutter/material.dart';

/// ダメージ数値がふわっと浮かび上がるウィジェット
class DamageFloat extends StatefulWidget {
  final String text;
  final Color color;
  final VoidCallback? onComplete;

  const DamageFloat({
    super.key,
    required this.text,
    required this.color,
    this.onComplete,
  });

  @override
  State<DamageFloat> createState() => _DamageFloatState();
}

class _DamageFloatState extends State<DamageFloat>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _offsetY;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _offsetY = Tween<double>(begin: 0, end: -60).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _opacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );
    _controller.forward().then((_) => widget.onComplete?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _offsetY.value),
        child: Opacity(
          opacity: _opacity.value,
          child: Text(
            widget.text,
            style: TextStyle(
              color: widget.color,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              shadows: const [Shadow(blurRadius: 8, color: Colors.black)],
            ),
          ),
        ),
      ),
    );
  }
}
