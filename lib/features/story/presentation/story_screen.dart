import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_assets.dart';

// ─────────────────────────────────────────────────────────
// データモデル
// ─────────────────────────────────────────────────────────
enum SpeakerType { narration, conko, boss, hero }

class StoryLine {
  final SpeakerType speaker;
  final String text;
  final String? speakerName;

  const StoryLine({
    required this.speaker,
    required this.text,
    this.speakerName,
  });

  factory StoryLine.fromJson(Map<String, dynamic> json, String bossName) {
    final speakerStr = json['speaker'] as String;
    SpeakerType speaker;
    String? speakerName;

    switch (speakerStr) {
      case 'conko':
        speaker = SpeakerType.conko;
        speakerName = 'コン子';
        break;
      case 'boss':
        speaker = SpeakerType.boss;
        speakerName = bossName;
        break;
      case 'hero':
        speaker = SpeakerType.hero;
        speakerName = '主人公';
        break;
      default:
        speaker = SpeakerType.narration;
        speakerName = null;
    }

    return StoryLine(
      speaker: speaker,
      text: json['text'] as String,
      speakerName: speakerName,
    );
  }
}

// ─────────────────────────────────────────────────────────
// StoryScreen
// ─────────────────────────────────────────────────────────
class StoryScreen extends StatefulWidget {
  final int chapterId;
  final bool isClear;

  const StoryScreen({
    super.key,
    required this.chapterId,
    this.isClear = false,
  });

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen>
    with TickerProviderStateMixin {
  List<StoryLine> _lines = [];
  int _currentIndex = 0;
  String _displayedText = '';
  bool _isTyping = false;
  bool _loaded = false;
  Timer? _typingTimer;

  late AnimationController _fadeCtrl;
  late Animation<double> _fade;
  late AnimationController _slideCtrl;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);

    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));

    _loadStory();
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStory() async {
    try {
      final jsonStr =
          await rootBundle.loadString('assets/data/story_data.json');
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final chapters = data['chapters'] as List;
      final chapter = chapters.firstWhere(
        (c) => c['id'] == widget.chapterId,
        orElse: () => null,
      );

      if (chapter == null) {
        _proceed();
        return;
      }

      final bossName =
          (chapter['boss_name'] as String?) ?? 'バグ';
      final sceneKey =
          widget.isClear ? 'clear_scene' : 'intro_scene';
      final rawLines = chapter[sceneKey] as List?;

      if (rawLines == null || rawLines.isEmpty) {
        _proceed();
        return;
      }

      final lines = rawLines
          .map((l) => StoryLine.fromJson(l as Map<String, dynamic>, bossName))
          .toList();

      if (mounted) {
        setState(() {
          _lines = lines;
          _loaded = true;
          _currentIndex = 0;
        });
        _fadeCtrl.forward();
        _startLine(0);
      }
    } catch (e) {
      _proceed();
    }
  }

  void _startLine(int index) {
    if (index >= _lines.length) return;
    _typingTimer?.cancel();

    _slideCtrl.reset();
    _slideCtrl.forward();

    setState(() {
      _displayedText = '';
      _isTyping = true;
    });

    final fullText = _lines[index].text;
    int charIndex = 0;

    _typingTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (charIndex >= fullText.length) {
        timer.cancel();
        setState(() => _isTyping = false);
        return;
      }
      setState(() {
        _displayedText = fullText.substring(0, ++charIndex);
      });
    });
  }

  void _onTap() {
    if (!_loaded) return;

    if (_isTyping) {
      // タイプ中 → 全文一括表示
      _typingTimer?.cancel();
      setState(() {
        _displayedText = _lines[_currentIndex].text;
        _isTyping = false;
      });
    } else {
      // 次のセリフへ
      final next = _currentIndex + 1;
      if (next >= _lines.length) {
        _proceed();
      } else {
        setState(() => _currentIndex = next);
        _startLine(next);
      }
    }
  }

  void _proceed() {
    if (widget.isClear) {
      context.go('/map');
    } else {
      context.go('/battle/${widget.chapterId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final current = (_loaded && _lines.isNotEmpty)
        ? _lines[_currentIndex]
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _onTap,
        child: Stack(
          children: [
            // ── 背景 ──
            Positioned.fill(
              child: Image.asset(
                AppAssets.battleBackground(widget.chapterId),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF0A1A0A)),
              ),
            ),
            Positioned.fill(
              child: Container(
                  color: Colors.black.withOpacity(0.6)),
            ),

            // ── キャラクタースプライト ──
            if (current != null)
              _CharacterSprite(
                speaker: current.speaker,
                chapterId: widget.chapterId,
                screenSize: screenSize,
              ),

            // ── メインコンテンツ ──
            SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  children: [
                    // チャプターラベル（上部）
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: widget.isClear
                                    ? AppColors.gold
                                    : AppColors.primary,
                              ),
                            ),
                            child: Text(
                              widget.isClear
                                  ? 'CHAPTER ${widget.chapterId}  CLEARED'
                                  : 'CHAPTER ${widget.chapterId}',
                              style: TextStyle(
                                color: widget.isClear
                                    ? AppColors.gold
                                    : AppColors.primary,
                                fontSize: 10,
                                letterSpacing: 3,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          // スキップボタン
                          GestureDetector(
                            onTap: _proceed,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'SKIP ▶▶',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // ── ダイアログボックス ──
                    if (current != null)
                      SlideTransition(
                        position: _slide,
                        child: _DialogBox(
                          line: current,
                          displayedText: _displayedText,
                          isTyping: _isTyping,
                          isLast: _currentIndex >= _lines.length - 1,
                          isClear: widget.isClear,
                          progress:
                              '${_currentIndex + 1} / ${_lines.length}',
                        ),
                      ),
                    const SizedBox(height: 16),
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

// ─────────────────────────────────────────────────────────
// キャラクタースプライト
// ─────────────────────────────────────────────────────────
class _CharacterSprite extends StatelessWidget {
  final SpeakerType speaker;
  final int chapterId;
  final Size screenSize;

  const _CharacterSprite({
    required this.speaker,
    required this.chapterId,
    required this.screenSize,
  });

  @override
  Widget build(BuildContext context) {
    final size = (screenSize.height * 0.5).clamp(180.0, 420.0);

    Widget sprite;
    Alignment alignment;

    switch (speaker) {
      case SpeakerType.conko:
        alignment = Alignment.bottomLeft;
        sprite = Padding(
          padding: EdgeInsets.only(
              left: 16, bottom: screenSize.height * 0.22),
          child: Image.asset(
            AppAssets.conkoNormal,
            width: size * 0.85,
            filterQuality: FilterQuality.high,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                Text('🧚', style: TextStyle(fontSize: size * 0.5)),
          ),
        );
        break;
      case SpeakerType.boss:
        alignment = Alignment.topCenter;
        sprite = Padding(
          padding: EdgeInsets.only(top: screenSize.height * 0.1),
          child: Image.asset(
            AppAssets.enemySprite(chapterId),
            width: size,
            filterQuality: FilterQuality.high,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        );
        break;
      case SpeakerType.hero:
        alignment = Alignment.bottomRight;
        sprite = Padding(
          padding: EdgeInsets.only(
              right: 16, bottom: screenSize.height * 0.22),
          child: Image.asset(
            AppAssets.heroNormal,
            width: size * 0.8,
            filterQuality: FilterQuality.high,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                Text('🧑', style: TextStyle(fontSize: size * 0.45)),
          ),
        );
        break;
      case SpeakerType.narration:
        return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: Align(alignment: alignment, child: sprite),
    );
  }
}

// ─────────────────────────────────────────────────────────
// ダイアログボックス
// ─────────────────────────────────────────────────────────
class _DialogBox extends StatelessWidget {
  final StoryLine line;
  final String displayedText;
  final bool isTyping;
  final bool isLast;
  final bool isClear;
  final String progress;

  const _DialogBox({
    required this.line,
    required this.displayedText,
    required this.isTyping,
    required this.isLast,
    required this.isClear,
    required this.progress,
  });

  Color get _speakerColor {
    switch (line.speaker) {
      case SpeakerType.conko:
        return AppColors.accent;
      case SpeakerType.boss:
        return AppColors.hpRed;
      case SpeakerType.hero:
        return AppColors.primary;
      case SpeakerType.narration:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNarration = line.speaker == SpeakerType.narration;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isNarration
            ? Colors.black.withOpacity(0.6)
            : Colors.black.withOpacity(0.85),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isNarration
              ? Colors.white12
              : _speakerColor.withOpacity(0.6),
          width: isNarration ? 1 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 発話者ラベル
          if (!isNarration && line.speakerName != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: _speakerColor.withOpacity(0.15),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(3),
                  topRight: Radius.circular(3),
                ),
                border: Border(
                  bottom: BorderSide(
                      color: _speakerColor.withOpacity(0.3)),
                ),
              ),
              child: Text(
                line.speakerName!,
                style: TextStyle(
                  color: _speakerColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),

          // テキスト本文
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              isNarration ? 12 : 10,
              14,
              10,
            ),
            child: Text(
              isNarration
                  ? '――  $displayedText'
                  : '「$displayedText${isTyping ? '|' : '」'}',
              style: TextStyle(
                color: isNarration
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
                fontSize: isNarration ? 13 : 15,
                height: 1.7,
                fontStyle: isNarration
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),

          // 下部：進捗 + タップ促進
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(
              children: [
                Text(
                  progress,
                  style: const TextStyle(
                    color: Colors.white24,
                    fontSize: 10,
                  ),
                ),
                const Spacer(),
                if (!isTyping)
                  Text(
                    isLast
                        ? (isClear ? '── マップへ ──' : '── 出発 ──')
                        : '── 次へ ──',
                    style: TextStyle(
                      color: _speakerColor.withOpacity(0.7),
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                if (isTyping)
                  const Text(
                    'タップで全表示',
                    style: TextStyle(
                      color: Colors.white24,
                      fontSize: 10,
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
