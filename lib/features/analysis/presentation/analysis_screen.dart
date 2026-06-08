import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/save_service.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  static const _chapterNames = [
    '序章', 'CH1\n変数', 'CH2\n演算子', 'CH3\n分岐', 'CH4\nループ',
    'CH5\n配列', 'CH6\nメソッド', 'CH7\nクラス', 'CH8\n継承', 'CH9\n抽象',
    'CH10\nポリモ', 'CH11\n例外', 'CH12\nコレクション', 'CH13\nラムダ',
    'CH14\n設計', 'CH15\n禁断', 'CH16\n深淵', 'CH17\n並列',
    'CH18\n腐敗', 'CH19\nΩ',
  ];

  @override
  Widget build(BuildContext context) {
    final stats = SaveService.loadAllChapterStats();
    final rates = List.generate(20, (i) {
      final s = stats[i] ?? [0, 0];
      return s[1] > 0 ? s[0] / s[1] : -1.0; // -1 = 未プレイ
    });
    final wrongCount = SaveService.loadWrongQuizIds().length;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Column(
          children: [
            _AnalysisHeader(wrongCount: wrongCount),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionTitle(title: '◆ 章別 正答率（棒グラフ）'),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 260,
                      child: _BarChart(rates: rates, labels: _chapterNames),
                    ),
                    const SizedBox(height: 32),
                    _SectionTitle(title: '◆ バランス分析（レーダーチャート）'),
                    const SizedBox(height: 12),
                    Center(
                      child: SizedBox(
                        width: 280,
                        height: 280,
                        child: _RadarChart(
                          rates: rates,
                          labels: _chapterNames,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _WeaknessHint(rates: rates, names: _chapterNames),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────

class _AnalysisHeader extends StatelessWidget {
  final int wrongCount;
  const _AnalysisHeader({required this.wrongCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        border: Border(
            bottom: BorderSide(color: Colors.cyan.withOpacity(0.4))),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/map'),
            child: const Text('← 戻る',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          const Spacer(),
          Column(
            children: [
              const Text('苦手分析',
                  style: TextStyle(
                      color: Colors.cyan,
                      fontSize: 12,
                      letterSpacing: 2)),
              Text('苦手問題: $wrongCount 問',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => context.push('/weakness'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.orange.withOpacity(0.6)),
              ),
              child: const Text('弱点克服',
                  style: TextStyle(
                      color: Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section Title ────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.cyan,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
      ),
    );
  }
}

// ─── Bar Chart ────────────────────────────────────────────

class _BarChart extends StatelessWidget {
  final List<double> rates;
  final List<String> labels;
  const _BarChart({required this.rates, required this.labels});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BarChartPainter(rates: rates, labels: labels),
      child: const SizedBox.expand(),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<double> rates;
  final List<String> labels;

  const _BarChartPainter({required this.rates, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    const labelHeight = 40.0;
    const axisWidth = 28.0;
    final chartW = size.width - axisWidth;
    final chartH = size.height - labelHeight;
    final barW = chartW / rates.length;

    // 背景グリッド
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.5;
    for (int i = 0; i <= 4; i++) {
      final y = chartH * (1 - i / 4);
      canvas.drawLine(
          Offset(axisWidth, y), Offset(size.width, y), gridPaint);
      _drawText(canvas, '${i * 25}%',
          Offset(0, y - 6), Colors.white38, 8);
    }

    // バー
    for (int i = 0; i < rates.length; i++) {
      final rate = rates[i];
      if (rate < 0) continue; // 未プレイ

      final color = _barColor(rate);
      final barH = chartH * rate;
      final left = axisWidth + i * barW + barW * 0.1;
      final right = axisWidth + (i + 1) * barW - barW * 0.1;
      final rect = Rect.fromLTRB(left, chartH - barH, right, chartH);

      canvas.drawRect(
        rect,
        Paint()..color = color.withOpacity(0.7),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      // パーセント表示
      if (rate > 0.15) {
        _drawText(canvas, '${(rate * 100).round()}%',
            Offset(left + (right - left) / 2 - 10, chartH - barH - 14),
            Colors.white70, 8);
      }
    }

    // X軸ラベル
    for (int i = 0; i < rates.length; i++) {
      final cx = axisWidth + i * barW + barW / 2;
      _drawText(canvas, labels[i].split('\n')[0],
          Offset(cx - 10, chartH + 4), Colors.white54, 7);
    }
  }

  Color _barColor(double rate) {
    if (rate >= 0.8) return Colors.green;
    if (rate >= 0.5) return Colors.amber;
    return Colors.red;
  }

  void _drawText(Canvas canvas, String text, Offset offset, Color color,
      double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
          text: text, style: TextStyle(color: color, fontSize: fontSize)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Radar Chart ──────────────────────────────────────────

class _RadarChart extends StatelessWidget {
  final List<double> rates;
  final List<String> labels;
  const _RadarChart({required this.rates, required this.labels});

  @override
  Widget build(BuildContext context) {
    // レーダーチャートはCH0〜14の主要15章のみ表示
    final mainRates = rates.sublist(0, 15);
    final mainLabels = labels.sublist(0, 15);
    return CustomPaint(
      painter: _RadarChartPainter(rates: mainRates, labels: mainLabels),
      child: const SizedBox.expand(),
    );
  }
}

class _RadarChartPainter extends CustomPainter {
  final List<double> rates;
  final List<String> labels;

  const _RadarChartPainter({required this.rates, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = min(cx, cy) * 0.65;
    final n = rates.length;

    // グリッド（5段階の蜘蛛の巣）
    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    for (int ring = 1; ring <= 5; ring++) {
      final r = radius * ring / 5;
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = 2 * pi * i / n - pi / 2;
        final x = cx + r * cos(angle);
        final y = cy + r * sin(angle);
        if (i == 0) path.moveTo(x, y);
        else path.lineTo(x, y);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // 軸線
    final axisPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.5;
    for (int i = 0; i < n; i++) {
      final angle = 2 * pi * i / n - pi / 2;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + radius * cos(angle), cy + radius * sin(angle)),
        axisPaint,
      );
    }

    // データ多角形
    final dataPath = Path();
    for (int i = 0; i < n; i++) {
      final rate = rates[i] < 0 ? 0.0 : rates[i];
      final angle = 2 * pi * i / n - pi / 2;
      final r = radius * rate;
      final x = cx + r * cos(angle);
      final y = cy + r * sin(angle);
      if (i == 0) {
        dataPath.moveTo(x, y);
      } else {
        dataPath.lineTo(x, y);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()..color = Colors.cyan.withOpacity(0.25),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = Colors.cyan
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );

    // 頂点ドット
    for (int i = 0; i < n; i++) {
      final rate = rates[i] < 0 ? 0.0 : rates[i];
      final angle = 2 * pi * i / n - pi / 2;
      final r = radius * rate;
      canvas.drawCircle(
        Offset(cx + r * cos(angle), cy + r * sin(angle)),
        3,
        Paint()..color = Colors.cyan,
      );
    }

    // ラベル
    for (int i = 0; i < n; i++) {
      final angle = 2 * pi * i / n - pi / 2;
      final lx = cx + (radius + 18) * cos(angle);
      final ly = cy + (radius + 18) * sin(angle);
      final label = labels[i].split('\n')[0];
      final tp = TextPainter(
        text: TextSpan(
            text: label,
            style: const TextStyle(color: Colors.white60, fontSize: 8)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lx - tp.width / 2, ly - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Weakness Hint ────────────────────────────────────────

class _WeaknessHint extends StatelessWidget {
  final List<double> rates;
  final List<String> names;
  const _WeaknessHint({required this.rates, required this.names});

  @override
  Widget build(BuildContext context) {
    // 正答率が低い順にソート（未プレイは除外）
    final played = <MapEntry<int, double>>[];
    for (int i = 0; i < rates.length; i++) {
      if (rates[i] >= 0) played.add(MapEntry(i, rates[i]));
    }
    played.sort((a, b) => a.value.compareTo(b.value));
    final weak = played.take(3).toList();

    if (weak.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white12),
        ),
        child: const Text('まだデータがありません。バトルで問題を解いてみよう！',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.07),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠ 苦手チャプター TOP3',
              style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...weak.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text(names[e.key].replaceAll('\n', ' '),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                    const Spacer(),
                    Text('${(e.value * 100).round()}%',
                        style: TextStyle(
                            color: e.value < 0.5 ? Colors.red : Colors.orange,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
