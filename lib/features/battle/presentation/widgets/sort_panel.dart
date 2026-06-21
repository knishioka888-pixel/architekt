import 'package:flutter/material.dart';
import '../../../../shared/models/quiz.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/battle_state.dart';

/// タイプC（並び替え）の回答ウィジェット
class SortPanel extends StatefulWidget {
  final Quiz quiz;
  final BattlePhase phase;
  final void Function(List<int> userOrder) onSortSubmitted;
  final VoidCallback onNext;

  const SortPanel({
    super.key,
    required this.quiz,
    required this.phase,
    required this.onSortSubmitted,
    required this.onNext,
  });

  @override
  State<SortPanel> createState() => _SortPanelState();
}

class _SortPanelState extends State<SortPanel> {
  late List<int> _currentOrder;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final n = widget.quiz.sortLines?.length ?? 0;
    _currentOrder = List<int>.generate(n, (i) => i);
  }

  @override
  void didUpdateWidget(SortPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 新しい問題に切り替わったらリセット
    if (oldWidget.quiz.id != widget.quiz.id) {
      final n = widget.quiz.sortLines?.length ?? 0;
      _currentOrder = List<int>.generate(n, (i) => i);
      _submitted = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sortLines = widget.quiz.sortLines ?? [];
    final isAnswered =
        widget.phase == BattlePhase.correct || widget.phase == BattlePhase.incorrect;

    if (isAnswered) {
      return _AnsweredSort(
        sortLines: sortLines,
        userOrder: _currentOrder,
        correctOrder: widget.quiz.correctOrder ?? [],
        isCorrect: widget.phase == BattlePhase.correct,
        onNext: widget.onNext,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ドラッグして正しい順番に並べよう',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 6),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (newIndex > oldIndex) newIndex--;
                final item = _currentOrder.removeAt(oldIndex);
                _currentOrder.insert(newIndex, item);
              });
            },
            children: [
              for (int i = 0; i < _currentOrder.length; i++)
                _SortLine(
                  key: ValueKey(_currentOrder[i]),
                  line: sortLines[_currentOrder[i]],
                  index: i + 1,
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitted
                  ? null
                  : () {
                      setState(() => _submitted = true);
                      widget.onSortSubmitted(List<int>.from(_currentOrder));
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
              ),
              child: const Text('この順番で確定！'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortLine extends StatelessWidget {
  final String line;
  final int index;

  const _SortLine({super.key, required this.line, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.buttonBorder.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Center(
              child: Text(
                '$index',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              line,
              style: const TextStyle(
                fontFamily: 'monospace',
                color: AppColors.textPrimary,
                fontSize: 11,
              ),
            ),
          ),
          const Icon(Icons.drag_handle, color: AppColors.textSecondary, size: 16),
        ],
      ),
    );
  }
}

/// 回答後の表示（正解・不正解を色で示す）
class _AnsweredSort extends StatelessWidget {
  final List<String> sortLines;
  final List<int> userOrder;
  final List<int> correctOrder;
  final bool isCorrect;
  final VoidCallback onNext;

  const _AnsweredSort({
    required this.sortLines,
    required this.userOrder,
    required this.correctOrder,
    required this.isCorrect,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final color = isCorrect ? AppColors.correctFlash : AppColors.incorrectFlash;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isCorrect) ...[
            Text(
              '正しい並び順:',
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            for (int i = 0; i < correctOrder.length; i++)
              _ResultLine(
                line: sortLines[correctOrder[i]],
                index: i + 1,
                isCorrectPos: userOrder.length > i && userOrder[i] == correctOrder[i],
                isCorrect: true,
              ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
              ),
              child: const Text('次へ →'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  final String line;
  final int index;
  final bool isCorrectPos;
  final bool isCorrect;

  const _ResultLine({
    required this.line,
    required this.index,
    required this.isCorrectPos,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isCorrect ? AppColors.correctFlash.withOpacity(0.08) : Colors.transparent;
    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.correctFlash.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Text(
            '$index.',
            style: TextStyle(
              color: AppColors.correctFlash,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              line,
              style: const TextStyle(
                fontFamily: 'monospace',
                color: AppColors.textPrimary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
