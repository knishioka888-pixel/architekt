import 'package:flutter/material.dart';
import '../../../../shared/models/quiz.dart';
import '../../../../core/constants/app_colors.dart';

class QuizPanel extends StatelessWidget {
  final Quiz quiz;
  const QuizPanel({super.key, required this.quiz});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.buttonBorder.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '【問題】',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              if (quiz.type == QuizType.fillB)
                _TypeBadge(label: '穴埋め', color: Colors.blue),
              if (quiz.type == QuizType.sortC)
                _TypeBadge(label: '並び替え', color: Colors.green),
              if (quiz.type == QuizType.debugE)
                _TypeBadge(label: 'デバッグ', color: Colors.orange),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            quiz.text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
            ),
          ),
          if (quiz.codeSnippet != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(4),
              ),
              child: _CodeWithBlank(
                code: quiz.codeSnippet!,
                isFill: quiz.type == QuizType.fillB,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _TypeBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// 穴埋め問題の [___] を黄色ハイライトで表示するコードブロック
class _CodeWithBlank extends StatelessWidget {
  final String code;
  final bool isFill;
  const _CodeWithBlank({required this.code, required this.isFill});

  @override
  Widget build(BuildContext context) {
    if (!isFill || !code.contains('[___]')) {
      return Text(
        code,
        style: const TextStyle(
          fontFamily: 'monospace',
          color: AppColors.accent,
          fontSize: 11,
        ),
      );
    }
    final parts = code.split('[___]');
    final spans = <InlineSpan>[];
    for (int i = 0; i < parts.length; i++) {
      spans.add(TextSpan(text: parts[i]));
      if (i < parts.length - 1) {
        spans.add(const TextSpan(
          text: '[   ]',
          style: TextStyle(
            backgroundColor: Color(0xFFFFEB3B),
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ));
      }
    }
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'monospace',
          color: AppColors.accent,
          fontSize: 11,
        ),
        children: spans,
      ),
    );
  }
}
