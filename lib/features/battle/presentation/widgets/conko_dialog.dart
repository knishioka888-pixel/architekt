import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_assets.dart';

/// コン子の台詞ウィジェット
class ConkoDialog extends StatelessWidget {
  final String message;
  final double scale;
  const ConkoDialog({super.key, required this.message, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // コン子アイコン
        Image.asset(
          AppAssets.conkoNormal,
          width: 54 * scale,
          height: 54 * scale,
          filterQuality: FilterQuality.none,
          errorBuilder: (_, __, ___) => Container(
            width: 54 * scale,
            height: 54 * scale,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accent),
            ),
            child: const Center(
              child: Text('コ', style: TextStyle(fontSize: 14, color: AppColors.accent)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        // 吹き出し
        Container(
          constraints: const BoxConstraints(maxWidth: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.accent.withOpacity(0.4)),
          ),
          child: Text(
            message,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
