import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/save_service.dart';
import '../../world_map/domain/progress_state.dart';
import '../../../shared/providers/player_provider.dart';
import '../../java_note/domain/java_note_state.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool   _bgmOn;
  late bool   _seOn;
  late double _bgmVolume;
  late double _seVolume;
  late String _timerMode;
  late bool   _hardMode;

  @override
  void initState() {
    super.initState();
    final a = AudioService.instance;
    _bgmOn     = a.bgmEnabled;
    _seOn      = a.seEnabled;
    _bgmVolume = a.bgmVolume;
    _seVolume  = a.seVolume;
    _timerMode = GameSettings.timerMode;
    _hardMode  = SaveService.loadHardMode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSoundSection(),
                    const SizedBox(height: 28),
                    _buildTimerSection(),
                    const SizedBox(height: 28),
                    _buildHardModeSection(),
                    const SizedBox(height: 28),
                    _buildDataSection(context),
                    const SizedBox(height: 16),
                    _buildCredit(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── ヘッダー ───────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.primary.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          const Text(
            '⚙  OPTIONS',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
              fontFamily: 'monospace',
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ── サウンドセクション ─────────────────────────────────────

  Widget _buildSoundSection() {
    return _Section(
      title: '🎵  サウンド',
      children: [
        _AudioRow(
          label: 'BGM',
          icon: Icons.music_note,
          enabled: _bgmOn,
          volume: _bgmVolume,
          onToggle: (v) {
            setState(() => _bgmOn = v);
            AudioService.instance.setBgmEnabled(v);
          },
          onVolumeChanged: (v) {
            setState(() => _bgmVolume = v);
            AudioService.instance.setBgmVolume(v);
          },
        ),
        const SizedBox(height: 20),
        _AudioRow(
          label: '効果音 (SE)',
          icon: Icons.volume_up,
          enabled: _seOn,
          volume: _seVolume,
          onToggle: (v) {
            setState(() => _seOn = v);
            AudioService.instance.setSeEnabled(v);
          },
          onVolumeChanged: (v) {
            setState(() => _seVolume = v);
            AudioService.instance.setSeVolume(v);
          },
        ),
      ],
    );
  }

  // ── タイマーセクション ────────────────────────────────────

  Widget _buildTimerSection() {
    return _Section(
      title: '⏱  タイマー速度',
      children: [
        Row(
          children: [
            _TimerButton(label: '速い\n10秒',    mode: 'fast',   current: _timerMode, onTap: _setTimer),
            const SizedBox(width: 10),
            _TimerButton(label: '普通\n15秒',    mode: 'normal', current: _timerMode, onTap: _setTimer),
            const SizedBox(width: 10),
            _TimerButton(label: 'ゆっくり\n25秒', mode: 'slow',   current: _timerMode, onTap: _setTimer),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '※ 次のバトルから反映されます',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }

  void _setTimer(String mode) {
    setState(() => _timerMode = mode);
    GameSettings.setTimerMode(mode);
  }

  // ── ハードモードセクション ────────────────────────────────

  Widget _buildHardModeSection() {
    return _Section(
      title: '💀  ハードモード',
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('ハードモード',
                      style: TextStyle(
                          color: AppColors.textPrimary, fontSize: 14)),
                  SizedBox(height: 2),
                  Text('制限時間½・HP60%・スコア×1.5',
                      style: TextStyle(
                          color: Colors.redAccent, fontSize: 11)),
                ],
              ),
            ),
            Switch(
              value: _hardMode,
              activeColor: Colors.redAccent,
              onChanged: (v) async {
                setState(() => _hardMode = v);
                await SaveService.saveHardMode(v);
              },
            ),
          ],
        ),
      ],
    );
  }

  // ── データセクション ──────────────────────────────────────

  Widget _buildDataSection(BuildContext context) {
    return _Section(
      title: '💾  セーブデータ',
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.buttonBorder.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'リセットすると全進捗・レベル・スキルが消去されます。',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _confirmReset(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.hpRed,
                    side: BorderSide(color: AppColors.hpRed.withOpacity(0.6)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text('データをリセット'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'リセット確認',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
        ),
        content: const Text(
          '全ての進捗・レベル・習得スキルが消去されます。\nこの操作は元に戻せません。',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'キャンセル',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              await SaveService.reset();
              ref.invalidate(progressProvider);
              ref.invalidate(playerProvider);
              ref.invalidate(javaNoteProvider);
              if (context.mounted) {
                Navigator.pop(dialogCtx);
                context.go('/');
              }
            },
            child: const Text(
              'リセット',
              style: TextStyle(
                color: AppColors.hpRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── クレジット ────────────────────────────────────────────

  Widget _buildCredit() {
    return Center(
      child: Column(
        children: [
          const Divider(color: Colors.white10),
          const SizedBox(height: 10),
          const Text(
            'BGM・SE: 魔王魂 (maou.audio)',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
          const SizedBox(height: 4),
          const Text(
            '© 2026 A&B Genesis',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// セクションコンテナ
// ─────────────────────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Divider(color: AppColors.primary.withOpacity(0.25), height: 1),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// オーディオ行（トグル＋スライダー）
// ─────────────────────────────────────────────────────────
class _AudioRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;

  const _AudioRow({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = enabled ? AppColors.primary : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: enabled
              ? AppColors.primary.withOpacity(0.3)
              : AppColors.buttonBorder.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: activeColor, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: activeColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Switch(
                value: enabled,
                onChanged: onToggle,
                activeColor: AppColors.primary,
                inactiveThumbColor: AppColors.textSecondary,
                inactiveTrackColor: AppColors.buttonBorder,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                volume < 0.01 ? Icons.volume_off : volume < 0.5 ? Icons.volume_down : Icons.volume_up,
                color: activeColor.withOpacity(0.6),
                size: 14,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: activeColor,
                    thumbColor: activeColor,
                    inactiveTrackColor: AppColors.buttonBorder.withOpacity(0.4),
                    overlayColor: activeColor.withOpacity(0.1),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    trackHeight: 3,
                  ),
                  child: Slider(
                    value: volume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    onChanged: enabled ? onVolumeChanged : null,
                  ),
                ),
              ),
              SizedBox(
                width: 38,
                child: Text(
                  '${(volume * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: activeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// タイマー選択ボタン
// ─────────────────────────────────────────────────────────
class _TimerButton extends StatelessWidget {
  final String label;
  final String mode;
  final String current;
  final ValueChanged<String> onTap;

  const _TimerButton({
    required this.label,
    required this.mode,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = mode == current;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary.withOpacity(0.15) : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? AppColors.primary.withOpacity(0.7)
                  : AppColors.buttonBorder.withOpacity(0.3),
              width: isActive ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? AppColors.primary : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              height: 1.6,
            ),
          ),
        ),
      ),
    );
  }
}
