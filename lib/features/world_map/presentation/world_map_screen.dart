import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/services/save_service.dart';
import '../../../shared/widgets/pressable.dart';
import '../domain/progress_state.dart';

// ─────────────────────────────────────────────────────────
// タイル種別（PIPOYA差し替え用に分離）
// ─────────────────────────────────────────────────────────
enum _TerrainType { grassland, forest, mountain, highland, dungeon }

Color _terrainColor(_TerrainType t) {
  switch (t) {
    case _TerrainType.grassland: return const Color(0xFF2D5A1B);
    case _TerrainType.forest:    return const Color(0xFF1A3A0D);
    case _TerrainType.mountain:  return const Color(0xFF4A3A2A);
    case _TerrainType.highland:  return const Color(0xFF2A1A3A);
    case _TerrainType.dungeon:   return const Color(0xFF1A0A1A);
  }
}

Color _terrainBorder(_TerrainType t) {
  switch (t) {
    case _TerrainType.grassland: return const Color(0xFF3D7A2B);
    case _TerrainType.forest:    return const Color(0xFF2A5A1D);
    case _TerrainType.mountain:  return const Color(0xFF6A5A4A);
    case _TerrainType.highland:  return const Color(0xFF4A2A5A);
    case _TerrainType.dungeon:   return const Color(0xFF3A1A3A);
  }
}

// ─────────────────────────────────────────────────────────
// メイン画面
// ─────────────────────────────────────────────────────────
class WorldMapScreen extends ConsumerWidget {
  const WorldMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF0A1A0A),
      body: Stack(
        children: [
          // 背景：全体マップ地形
          const Positioned.fill(child: _OverworldBackground()),
          SafeArea(
            child: Column(
              children: [
                const _MapHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: _WorldMapBody(progress: progress),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 背景：DQ風オーバーワールド地形
// ─────────────────────────────────────────────────────────
class _OverworldBackground extends StatelessWidget {
  const _OverworldBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TerrainPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _TerrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tileSize = 16.0;
    final cols = (size.width / tileSize).ceil() + 1;
    final rows = (size.height / tileSize).ceil() + 1;

    // 地形マップを縦位置で決定（上から草原→森→山→高原→ダンジョン）
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final ratio = row / rows;
        final terrain = _terrainAt(ratio, col, cols);
        final color = _terrainColor(terrain);
        final border = _terrainBorder(terrain);

        final rect = Rect.fromLTWH(
          col * tileSize,
          row * tileSize,
          tileSize - 0.5,
          tileSize - 0.5,
        );

        canvas.drawRect(rect, Paint()..color = color);
        canvas.drawRect(
          rect,
          Paint()
            ..color = border.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.3,
        );
      }
    }

    // 水辺（上端・下端）
    final waterPaint = Paint()..color = const Color(0xFF0A1A3A);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, tileSize * 1.5), waterPaint);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - tileSize * 1.5, size.width, tileSize * 1.5),
      waterPaint,
    );
  }

  _TerrainType _terrainAt(double ratio, int col, int cols) {
    // ノイズ的な揺らぎ
    final wave = math.sin(col * 0.8) * 0.05;
    final r = ratio + wave;

    if (r < 0.30) return col % 7 < 2 ? _TerrainType.forest : _TerrainType.grassland;
    if (r < 0.55) return col % 5 < 2 ? _TerrainType.forest : _TerrainType.mountain;
    if (r < 0.78) return _TerrainType.highland;
    return _TerrainType.dungeon;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────
// ヘッダー
// ─────────────────────────────────────────────────────────
class _MapHeader extends StatelessWidget {
  const _MapHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        border: const Border(
          bottom: BorderSide(color: Color(0xFF2D5A1B), width: 1),
        ),
      ),
      child: Row(
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '＊ バグの大地 ＊',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              Text(
                'WORLD  MAP',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
          const Spacer(),
          _HeaderBtn(
            icon: '🗼',
            label: '無限塔',
            color: Colors.purple,
            onTap: () => context.push('/tower'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '📊',
            label: '分析',
            color: Colors.cyan,
            onTap: () => context.push('/analysis'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '💪',
            label: '弱点克服',
            color: Colors.orange,
            onTap: () => context.push('/weakness'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '⚔️',
            label: 'スキル',
            color: AppColors.gold,
            onTap: () => context.push('/skill'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '📓',
            label: 'ノート',
            color: AppColors.accent,
            onTap: () => context.push('/note'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '🏆',
            label: '実績',
            color: AppColors.gold,
            onTap: () => context.push('/achievements'),
          ),
          const SizedBox(width: 8),
          _HeaderBtn(
            icon: '⚙️',
            label: '設定',
            color: AppColors.textSecondary,
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }
}

class _HeaderBtn extends StatelessWidget {
  final String icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _HeaderBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.65)],
          ),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.6)),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.2), blurRadius: 6),
          ],
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// マップ本体
// ─────────────────────────────────────────────────────────
class _WorldMapBody extends StatelessWidget {
  final ProgressState progress;
  const _WorldMapBody({required this.progress});

  _ChapterInfo _ch(int id, String name, String subtitle, String icon) =>
      _ChapterInfo(
        id: id,
        name: name,
        subtitle: subtitle,
        icon: icon,
        unlocked: progress.isUnlocked(id),
        cleared: progress.isCleared(id),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── 基礎編（草原エリア）──
        _TerrainArea(
          areaName: '基礎編',
          areaSubtitle: '～ 草原と森の大地 ～',
          terrain: _TerrainType.grassland,
          areaColor: const Color(0xFF4CAF50),
          chapters: [
            _ch(0,  '序章',  'コードの最初の一行', '🏘️'),
            _ch(1,  'CH1',  '変数の野原',         '🏘️'),
            _ch(2,  'CH2',  '演算子の工房',        '🔧'),
            _ch(3,  'CH3',  '分岐の迷宮',          '🌲'),
            _ch(4,  'CH4',  '繰り返しの塔',        '🗼'),
            _ch(5,  'CH5',  '配列の砂漠',          '🏜️'),
            _ch(6,  'CH6',  'メソッドの森',        '🌳'),
          ],
        ),
        _AreaConnector(color: Colors.brown.shade700),

        // ── 中級編（山岳エリア）──
        _TerrainArea(
          areaName: '中級編',
          areaSubtitle: '～ OOPの霊峰 ～',
          terrain: _TerrainType.mountain,
          areaColor: Colors.orange,
          chapters: [
            _ch(7,  'CH7',  'クラスの城',           '🏰'),
            _ch(8,  'CH8',  '継承の霊峰',           '⛰️'),
            _ch(9,  'CH9',  '抽象の神殿',           '🛕'),
            _ch(10, 'CH10', 'ポリモーフィズムの頂上','🏔️'),
            _ch(11, 'CH11', '例外処理の廃坑',       '⚒️'),
          ],
        ),
        _AreaConnector(color: Colors.purple.shade700),

        // ── 上級編（高原エリア）──
        _TerrainArea(
          areaName: '上級編',
          areaSubtitle: '～ 魔法の高原 ～',
          terrain: _TerrainType.highland,
          areaColor: Colors.purple,
          chapters: [
            _ch(12, 'CH12', 'コレクションの大市場', '🏪'),
            _ch(13, 'CH13', 'ラムダの高原',         '✨'),
          ],
        ),
        _AreaConnector(color: Colors.red.shade900),

        // ── 最終決戦 ──
        _FinalBossNode(
          unlocked: progress.isUnlocked(14),
          cleared: progress.isCleared(14),
        ),

        // ── 裏ボスエリア（CH14クリア後に出現）──
        if (progress.isCleared(14)) ...[
          _AreaConnector(color: const Color(0xFF880000)),
          _HiddenBossArea(progress: progress),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// 地形エリアブロック
// ─────────────────────────────────────────────────────────
class _TerrainArea extends StatelessWidget {
  final String areaName;
  final String areaSubtitle;
  final _TerrainType terrain;
  final Color areaColor;
  final List<_ChapterInfo> chapters;

  const _TerrainArea({
    required this.areaName,
    required this.areaSubtitle,
    required this.terrain,
    required this.areaColor,
    required this.chapters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _terrainColor(terrain).withOpacity(0.85),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
            color: _terrainBorder(terrain).withOpacity(0.8), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 6,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // エリアヘッダー（DQ風メニュータイトル）
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(
                    color: areaColor.withOpacity(0.5), width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '[ $areaName ]',
                  style: TextStyle(
                    color: areaColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  areaSubtitle,
                  style: TextStyle(
                    color: areaColor.withOpacity(0.7),
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          // チャプターノード
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: chapters.asMap().entries.map((entry) {
                final i = entry.key;
                final ch = entry.value;
                return Column(
                  children: [
                    _LocationNode(
                      info: ch,
                      accentColor: areaColor,
                      onTap: ch.unlocked
                          ? () => context.push('/story/${ch.id}')
                          : null,
                    ),
                    if (i < chapters.length - 1)
                      _RoadConnector(
                        unlocked: chapters[i + 1].unlocked,
                        color: areaColor,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// エリア間コネクタ
// ─────────────────────────────────────────────────────────
class _AreaConnector extends StatelessWidget {
  final Color color;
  const _AreaConnector({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 3,
            height: 24,
            color: color.withOpacity(0.6),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// チャプター情報モデル
// ─────────────────────────────────────────────────────────
class _ChapterInfo {
  final int id;
  final String name;
  final String subtitle;
  final String icon;
  final bool unlocked;
  final bool cleared;
  const _ChapterInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.unlocked,
    required this.cleared,
  });
}

// ─────────────────────────────────────────────────────────
// ロケーションノード（DQ風）
// ─────────────────────────────────────────────────────────
class _LocationNode extends StatelessWidget {
  final _ChapterInfo info;
  final Color accentColor;
  final VoidCallback? onTap;

  const _LocationNode({
    required this.info,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLocked = !info.unlocked;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isLocked
              ? Colors.black.withOpacity(0.3)
              : info.cleared
                  ? accentColor.withOpacity(0.15)
                  : Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
            color: info.cleared
                ? accentColor
                : isLocked
                    ? Colors.white10
                    : accentColor.withOpacity(0.5),
            width: info.cleared ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // ロケーションアイコン
            SizedBox(
              width: 40,
              child: Text(
                isLocked ? '🔒' : info.icon,
                style: TextStyle(
                  fontSize: isLocked ? 16 : 20,
                  color: isLocked ? Colors.white24 : null,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 10),

            // テキスト
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.name,
                    style: TextStyle(
                      color: isLocked
                          ? Colors.white24
                          : accentColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.subtitle,
                    style: TextStyle(
                      color: isLocked
                          ? Colors.white24
                          : AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: info.unlocked
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            // ステータスバッジ
            if (info.cleared) ...[
              _RankBadge(chapterId: info.id),
              const SizedBox(width: 4),
              _Badge(label: 'CLEAR', color: accentColor),
            ] else if (info.unlocked)
              _Badge(label: '► 突入', color: accentColor)
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int chapterId;
  const _RankBadge({required this.chapterId});

  @override
  Widget build(BuildContext context) {
    final rank = SaveService.loadBestRank(chapterId);
    if (rank.isEmpty) return const SizedBox.shrink();
    final color = RankService.rankColor(rank);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color.withOpacity(0.8)),
      ),
      child: Text(rank,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 道（コネクタライン）
// ─────────────────────────────────────────────────────────
class _RoadConnector extends StatelessWidget {
  final bool unlocked;
  final Color color;
  const _RoadConnector({required this.unlocked, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: SizedBox(
        height: 14,
        child: CustomPaint(
          painter: _RoadPainter(
            color: unlocked ? color.withOpacity(0.7) : Colors.white10,
          ),
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  final Color color;
  const _RoadPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    // DQ風の道：短い横線で縦につなぐ
    const seg = 4.0;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(0, y),
        Offset(0, math.min(y + seg * 0.6, size.height)),
        paint,
      );
      y += seg;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────
// 裏ボスエリア（CH15-19）
// ─────────────────────────────────────────────────────────
class _HiddenBossArea extends StatelessWidget {
  final ProgressState progress;
  const _HiddenBossArea({required this.progress});

  _ChapterInfo _ch(int id, String name, String subtitle, String icon) =>
      _ChapterInfo(
        id: id,
        name: name,
        subtitle: subtitle,
        icon: icon,
        unlocked: progress.isUnlocked(id),
        cleared: progress.isCleared(id),
      );

  @override
  Widget build(BuildContext context) {
    const areaColor = Color(0xFFCC2244);
    const terrain = _TerrainType.dungeon;
    final chapters = [
      _ch(15, 'CH15', 'デザインパターンの禁殿', '🔮'),
      _ch(16, 'CH16', 'ラムダの深淵',           '🌀'),
      _ch(17, 'CH17', 'スレッド混沌体の巣窟',   '⚡'),
      _ch(18, 'CH18', '腐敗コードの城塞',        '☠️'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _terrainColor(terrain).withOpacity(0.9),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: areaColor.withOpacity(0.6), width: 2),
        boxShadow: [
          BoxShadow(color: areaColor.withOpacity(0.2), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              border: Border(
                bottom: BorderSide(color: areaColor.withOpacity(0.5), width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '[ 裏ボスエリア ]',
                  style: TextStyle(
                    color: areaColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  '～ 虚無の深淵 ～',
                  style: TextStyle(
                    color: areaColor.withOpacity(0.7),
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                ...chapters.asMap().entries.map((entry) {
                  final i = entry.key;
                  final ch = entry.value;
                  final nextUnlocked = i < chapters.length - 1
                      ? chapters[i + 1].unlocked
                      : progress.isUnlocked(19);
                  return Column(
                    children: [
                      _LocationNode(
                        info: ch,
                        accentColor: areaColor,
                        onTap: ch.unlocked
                            ? () => context.push('/story/${ch.id}')
                            : null,
                      ),
                      _RoadConnector(
                          unlocked: nextUnlocked, color: areaColor),
                    ],
                  );
                }),
                _HiddenFinalBossNode(
                  unlocked: progress.isUnlocked(19),
                  cleared: progress.isCleared(19),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 裏ボス最終ノード（CH19 NULLUS-Ω）
// ─────────────────────────────────────────────────────────
class _HiddenFinalBossNode extends StatelessWidget {
  final bool unlocked;
  final bool cleared;
  const _HiddenFinalBossNode({required this.unlocked, required this.cleared});

  @override
  Widget build(BuildContext context) {
    const crimson = Color(0xFFCC2244);
    return GestureDetector(
      onTap: unlocked ? () => context.push('/story/19') : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0A0005).withOpacity(unlocked ? 0.95 : 0.6),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: cleared
                ? Colors.amber.withOpacity(0.8)
                : unlocked
                    ? crimson.withOpacity(0.9)
                    : Colors.white12,
            width: unlocked ? 2 : 1,
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: (cleared ? Colors.amber : crimson).withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (unlocked ? crimson : Colors.grey).withOpacity(0.15),
                border: Border.all(
                  color: unlocked ? crimson.withOpacity(0.7) : Colors.white12,
                ),
              ),
              child: Center(
                child: Text(
                  cleared ? '💀' : unlocked ? '👁️' : '🔒',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '[ CHAPTER 19 ]  究極の深淵',
                    style: TextStyle(
                      color: unlocked ? crimson : Colors.white24,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '虚無の皇帝  NULLUS-Ω',
                    style: TextStyle(
                      color: unlocked ? Colors.white70 : Colors.white24,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '全ての知識を持つ者のみが辿り着ける',
                    style: TextStyle(
                      color: unlocked ? crimson : Colors.white24,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (cleared)
              _Badge(label: '★ CLEAR', color: Colors.amber)
            else if (unlocked)
              _Badge(label: '► 突入', color: crimson)
            else
              const Text('🔒',
                  style: TextStyle(fontSize: 20, color: Colors.white24)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// 最終決戦ノード
// ─────────────────────────────────────────────────────────
class _FinalBossNode extends StatelessWidget {
  final bool unlocked;
  final bool cleared;
  const _FinalBossNode({
    required this.unlocked,
    required this.cleared,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: unlocked ? () => context.push('/story/14') : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0A1A).withOpacity(unlocked ? 0.95 : 0.6),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: cleared
                ? Colors.amber.withOpacity(0.8)
                : unlocked
                    ? Colors.red.withOpacity(0.8)
                    : Colors.white12,
            width: unlocked ? 2 : 1,
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: (cleared ? Colors.amber : Colors.red).withOpacity(0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (unlocked ? Colors.red : Colors.grey).withOpacity(0.15),
                border: Border.all(
                  color: unlocked
                      ? Colors.red.withOpacity(0.6)
                      : Colors.white12,
                ),
              ),
              child: Center(
                child: Text(
                  cleared ? '💀' : unlocked ? '👹' : '🔒',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '[ CHAPTER 14 ]  最終決戦',
                    style: TextStyle(
                      color: unlocked ? Colors.red : Colors.white24,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'バグの大地の核心',
                    style: TextStyle(
                      color: unlocked ? Colors.white70 : Colors.white24,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '大バグ神  NULLUS  が待ち受ける',
                    style: TextStyle(
                      color: unlocked ? Colors.red : Colors.white24,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (cleared)
              _Badge(label: '★ CLEAR', color: Colors.amber)
            else if (unlocked)
              _Badge(label: '► 突入', color: Colors.red)
            else
              const Text('🔒',
                  style: TextStyle(fontSize: 20, color: Colors.white24)),
          ],
        ),
      ),
    );
  }
}
