import 'package:audioplayers/audioplayers.dart';
import 'save_service.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _bgm = AudioPlayer();
  final AudioPlayer _se  = AudioPlayer();

  bool   _bgmEnabled = true;
  bool   _seEnabled  = true;
  double _bgmVolume  = 0.5;
  double _seVolume   = 0.8;
  String? _currentBgmPath;

  bool   get bgmEnabled => _bgmEnabled;
  bool   get seEnabled  => _seEnabled;
  double get bgmVolume  => _bgmVolume;
  double get seVolume   => _seVolume;

  /// Hive初期化後に呼ぶ
  void loadSettings() {
    _bgmEnabled = SaveService.loadBgmOn();
    _seEnabled  = SaveService.loadSeOn();
    _bgmVolume  = SaveService.loadBgmVolume();
    _seVolume   = SaveService.loadSeVolume();
    _bgm.setVolume(_bgmVolume);
  }

  Future<void> playBgm(String assetSourcePath) async {
    if (!_bgmEnabled) return;
    if (_currentBgmPath == assetSourcePath) return;
    _currentBgmPath = assetSourcePath;
    try {
      await _bgm.stop();
      await _bgm.setVolume(_bgmVolume);
      await _bgm.setReleaseMode(ReleaseMode.loop);
      await _bgm.play(AssetSource(assetSourcePath));
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    _currentBgmPath = null;
    try { await _bgm.stop(); } catch (_) {}
  }

  Future<void> playSe(String assetSourcePath) async {
    if (!_seEnabled) return;
    try {
      await _se.setVolume(_seVolume);
      await _se.stop();
      await _se.play(AssetSource(assetSourcePath));
    } catch (_) {}
  }

  void setBgmEnabled(bool enabled) {
    _bgmEnabled = enabled;
    SaveService.saveAudioSettings(bgmOn: enabled);
    if (!enabled) {
      _bgm.stop();
    } else if (_currentBgmPath != null) {
      final path = _currentBgmPath!;
      _currentBgmPath = null;
      playBgm(path);
    }
  }

  void setSeEnabled(bool enabled) {
    _seEnabled = enabled;
    SaveService.saveAudioSettings(seOn: enabled);
  }

  Future<void> setBgmVolume(double v) async {
    _bgmVolume = v.clamp(0.0, 1.0);
    await _bgm.setVolume(_bgmVolume);
    SaveService.saveAudioSettings(bgmVolume: _bgmVolume);
  }

  void setSeVolume(double v) {
    _seVolume = v.clamp(0.0, 1.0);
    SaveService.saveAudioSettings(seVolume: _seVolume);
  }

  Future<void> dispose() async {
    await _bgm.dispose();
    await _se.dispose();
  }
}
