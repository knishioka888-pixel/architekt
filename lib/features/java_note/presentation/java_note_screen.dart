import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../domain/java_note_state.dart';

class JavaNoteScreen extends ConsumerStatefulWidget {
  const JavaNoteScreen({super.key});

  @override
  ConsumerState<JavaNoteScreen> createState() => _JavaNoteScreenState();
}

class _JavaNoteScreenState extends ConsumerState<JavaNoteScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = ref.watch(javaNoteProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Row(
          children: [
            const Text('📓', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            const Text(
              'Javaノート',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${note.totalCount}概念',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: '概念リスト'),
            Tab(text: '知識マップ'),
          ],
        ),
      ),
      body: note.totalCount == 0
          ? const _EmptyNoteView()
          : TabBarView(
              controller: _tabController,
              children: [
                _ConceptListTab(note: note),
                _KnowledgeMapTab(note: note),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 空の状態
// ─────────────────────────────────────────────────────────
class _EmptyNoteView extends StatelessWidget {
  const _EmptyNoteView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📓', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text(
            'まだ何も習得していません',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'バトルに勝利すると\n習得した概念がここに記録されます',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary.withOpacity(0.6),
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// タブ1：概念リスト
// ─────────────────────────────────────────────────────────
class _ConceptListTab extends StatelessWidget {
  final JavaNoteState note;
  const _ConceptListTab({required this.note});

  @override
  Widget build(BuildContext context) {
    final byChapter = note.byChapter;
    final chapterIds = byChapter.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: chapterIds.length,
      itemBuilder: (context, index) {
        final chId = chapterIds[index];
        final concepts = byChapter[chId]!;
        return _ChapterConceptGroup(
          chapterId: chId,
          concepts: concepts,
        );
      },
    );
  }
}

class _ChapterConceptGroup extends StatefulWidget {
  final int chapterId;
  final List<LearnedConcept> concepts;

  const _ChapterConceptGroup({
    required this.chapterId,
    required this.concepts,
  });

  @override
  State<_ChapterConceptGroup> createState() => _ChapterConceptGroupState();
}

class _ChapterConceptGroupState extends State<_ChapterConceptGroup> {
  bool _expanded = true;

  Color get _chapterColor {
    if (widget.chapterId <= 6) return AppColors.primary;
    if (widget.chapterId <= 11) return Colors.orange;
    return Colors.purple;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _chapterColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // チャプターヘッダー（タップで折りたたみ）
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _chapterColor.withOpacity(0.08),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(9),
                  bottom: _expanded
                      ? Radius.zero
                      : const Radius.circular(9),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    widget.concepts.first.chapterTitle,
                    style: TextStyle(
                      color: _chapterColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _chapterColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${widget.concepts.length}概念',
                      style: TextStyle(
                        color: _chapterColor,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: _chapterColor,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          // 概念カード一覧
          if (_expanded)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: widget.concepts
                    .map((c) => _ConceptCard(
                          concept: c,
                          color: _chapterColor,
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _ConceptCard extends StatefulWidget {
  final LearnedConcept concept;
  final Color color;
  const _ConceptCard({required this.concept, required this.color});

  @override
  State<_ConceptCard> createState() => _ConceptCardState();
}

class _ConceptCardState extends State<_ConceptCard> {
  bool _showDetail = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _showDetail = !_showDetail),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _showDetail
              ? widget.color.withOpacity(0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _showDetail
                ? widget.color.withOpacity(0.4)
                : Colors.white12,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, color: widget.color, size: 8),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.concept.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (!_showDetail)
                  const Text(
                    'タップで詳細',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  _showDetail ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.textSecondary,
                  size: 16,
                ),
              ],
            ),
            if (_showDetail) ...[
              const SizedBox(height: 8),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: widget.color.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: widget.color.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline,
                            color: widget.color, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          'ポイント',
                          style: TextStyle(
                            color: widget.color,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.concept.explanation,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.school_outlined,
                      color: widget.color.withOpacity(0.5), size: 12),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.concept.chapterTitle} で習得',
                    style: TextStyle(
                      color: widget.color.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// タブ2：知識マップ
// ─────────────────────────────────────────────────────────
class _KnowledgeMapTab extends StatelessWidget {
  final JavaNoteState note;
  const _KnowledgeMapTab({required this.note});

  @override
  Widget build(BuildContext context) {
    final byChapter = note.byChapter;
    final chapterIds = byChapter.keys.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 凡例
          _MapLegend(),
          const SizedBox(height: 16),

          // チャプター横断の概念フロー
          ...chapterIds.map((chId) {
            final concepts = byChapter[chId]!;
            return _ChapterMapRow(
              chapterId: chId,
              concepts: concepts,
              note: note,
            );
          }),

          const SizedBox(height: 24),
          // 進捗メーター
          _ProgressMeter(learnedCount: note.totalCount),
        ],
      ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendItem(color: AppColors.primary, label: '基礎編'),
        const SizedBox(width: 16),
        _LegendItem(color: Colors.orange, label: '中級編'),
        const SizedBox(width: 16),
        _LegendItem(color: Colors.purple, label: '上級編'),
        const Spacer(),
        const Text(
          '→ つながり',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }
}

class _ChapterMapRow extends StatelessWidget {
  final int chapterId;
  final List<LearnedConcept> concepts;
  final JavaNoteState note;

  const _ChapterMapRow({
    required this.chapterId,
    required this.concepts,
    required this.note,
  });

  Color get _color {
    if (chapterId <= 6) return AppColors.primary;
    if (chapterId <= 11) return Colors.orange;
    return Colors.purple;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // チャプター行ラベル
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            concepts.first.chapterTitle,
            style: TextStyle(
              color: _color.withOpacity(0.7),
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
        ),
        // 概念ノードを横並び
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: concepts.asMap().entries.map((entry) {
              final i = entry.key;
              final concept = entry.value;
              // この概念から他チャプターへのつながりがあるか
              final hasLink = conceptLinks.any(
                (l) => l.fromId == concept.name && note.hasConcept(l.toId),
              );
              return Row(
                children: [
                  _MapConceptNode(
                    concept: concept,
                    color: _color,
                    hasOutgoingLink: hasLink,
                  ),
                  if (i < concepts.length - 1)
                    _HorizontalArrow(color: _color),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(color: Colors.white12, height: 1),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _MapConceptNode extends StatelessWidget {
  final LearnedConcept concept;
  final Color color;
  final bool hasOutgoingLink;

  const _MapConceptNode({
    required this.concept,
    required this.color,
    required this.hasOutgoingLink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasOutgoingLink ? color : color.withOpacity(0.4),
          width: hasOutgoingLink ? 1.5 : 1,
        ),
        boxShadow: hasOutgoingLink
            ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 6)]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasOutgoingLink)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(Icons.link, color: color, size: 12),
            ),
          Text(
            concept.name,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalArrow extends StatelessWidget {
  final Color color;
  const _HorizontalArrow({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Icon(
        Icons.arrow_forward,
        color: color.withOpacity(0.4),
        size: 14,
      ),
    );
  }
}

class _ProgressMeter extends StatelessWidget {
  final int learnedCount;
  // Java全体の目標概念数（CH0〜14全部）
  static const int totalTarget = 60;

  const _ProgressMeter({required this.learnedCount});

  @override
  Widget build(BuildContext context) {
    final ratio = (learnedCount / totalTarget).clamp(0.0, 1.0);
    final percent = (ratio * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Java習得度',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: Colors.white12,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.accent),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$learnedCount / $totalTarget 概念習得',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
