import 'package:hive_flutter/hive_flutter.dart';
import '../../shared/models/player.dart';
import '../../features/world_map/domain/progress_state.dart';
import '../constants/app_constants.dart';

/// Hiveを使ったセーブデータ管理サービス
class SaveService {
  static const _boxName = 'save_data';
  static const _keyCleared = 'clearedChapters';
  static const _keyCurrent = 'currentChapterId';
  static const _keyLevel = 'playerLevel';
  static const _keyExp = 'playerExp';
  static const _keyExpNext = 'playerExpToNextLevel';
  static const _keyMaxHp = 'playerMaxHp';
  static const _keySp = 'playerSp';
  static const _keyConcepts = 'learnedConcepts';
  static const _keySkills = 'equippedSkills';

  // 正誤記録
  static const _keyWrongIds    = 'wrongQuizIds';
  static const _keyChCorrect   = 'chCorrect_';
  static const _keyChTotal     = 'chTotal_';

  // 無限塔
  static const _keyTowerBest        = 'towerBestFloor';
  static const _keyTowerBestCombo   = 'towerBestCombo';
  static const _keyTowerBestNoMiss  = 'towerBestNoMissFloor';
  static const _keyTowerTotalRuns   = 'towerTotalRuns';
  static const _keyTowerBossDefeats = 'towerBossDefeats';

  // 設定
  static const _keyBgmOn     = 'bgmOn';
  static const _keySeOn      = 'seOn';
  static const _keyBgmVolume = 'bgmVolume';
  static const _keySeVolume  = 'seVolume';
  static const _keyTimerMode    = 'timerMode';
  static const _keyVolumeVer   = 'volumeVersion';
  static const _currentVolumeVer = 2; // 音量デフォルト変更時にインクリメント

  static late Box _box;

  /// main.dart の Hive.initFlutter() 後に必ず呼ぶ
  static Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    await _migrateVolumeDefaults();
  }

  /// 音量デフォルト値をバージョン管理で強制適用
  static Future<void> _migrateVolumeDefaults() async {
    final saved = _box.get(_keyVolumeVer, defaultValue: 0) as int;
    if (saved < _currentVolumeVer) {
      await _box.put(_keyBgmVolume, 0.1);
      await _box.put(_keySeVolume,  0.2);
      await _box.put(_keyVolumeVer, _currentVolumeVer);
    }
  }

  // ─── 進捗 ────────────────────────────────────────────────

  static ProgressState loadProgress() {
    final rawCleared = _box.get(_keyCleared, defaultValue: <int>[]);
    final cleared = (rawCleared as List).cast<int>().toSet();
    final current = _box.get(_keyCurrent, defaultValue: 1) as int;
    return ProgressState(clearedChapters: cleared, currentChapterId: current);
  }

  static Future<void> saveProgress(ProgressState state) async {
    await _box.put(_keyCleared, state.clearedChapters.toList());
    await _box.put(_keyCurrent, state.currentChapterId);
  }

  // ─── プレイヤー ──────────────────────────────────────────

  static Player loadPlayer() {
    final level = _box.get(_keyLevel, defaultValue: 1) as int;
    final exp = _box.get(_keyExp, defaultValue: 0) as int;
    final expNext = _box.get(_keyExpNext, defaultValue: 100) as int;
    final maxHp = _box.get(_keyMaxHp, defaultValue: AppConstants.playerMaxHp) as int;
    final sp = _box.get(_keySp, defaultValue: AppConstants.playerMaxSp) as int;
    final rawConcepts = _box.get(_keyConcepts, defaultValue: <String>[]);
    final concepts = (rawConcepts as List).cast<String>();
    final rawSkills = _box.get(_keySkills, defaultValue: <String>[]);
    final skills = (rawSkills as List).cast<String>();

    return Player(
      hp: maxHp,
      maxHp: maxHp,
      sp: sp,
      maxSp: AppConstants.playerMaxSp,
      level: level,
      exp: exp,
      expToNextLevel: expNext,
      learnedConcepts: concepts,
      equippedSkills: skills,
    );
  }

  static Future<void> savePlayer(Player player) async {
    await _box.put(_keyLevel, player.level);
    await _box.put(_keyExp, player.exp);
    await _box.put(_keyExpNext, player.expToNextLevel);
    await _box.put(_keyMaxHp, player.maxHp);
    await _box.put(_keySp, player.sp);
    await _box.put(_keyConcepts, player.learnedConcepts);
    await _box.put(_keySkills, player.equippedSkills);
  }

  /// デバッグ用：セーブデータを全消去
  static Future<void> reset() async {
    await _box.clear();
  }

  // ─── オーディオ設定 ──────────────────────────────────────

  static bool   loadBgmOn()     => _box.get(_keyBgmOn,     defaultValue: true)  as bool;
  static bool   loadSeOn()      => _box.get(_keySeOn,      defaultValue: true)  as bool;
  static double loadBgmVolume() => (_box.get(_keyBgmVolume, defaultValue: 0.1) as num).toDouble();
  static double loadSeVolume()  => (_box.get(_keySeVolume,  defaultValue: 0.2) as num).toDouble();
  static String loadTimerMode() => _box.get(_keyTimerMode, defaultValue: 'normal') as String;

  static void saveAudioSettings({bool? bgmOn, bool? seOn, double? bgmVolume, double? seVolume}) {
    if (bgmOn != null)     _box.put(_keyBgmOn,     bgmOn);
    if (seOn != null)      _box.put(_keySeOn,      seOn);
    if (bgmVolume != null) _box.put(_keyBgmVolume, bgmVolume);
    if (seVolume != null)  _box.put(_keySeVolume,  seVolume);
  }

  static Future<void> saveTimerMode(String mode) => _box.put(_keyTimerMode, mode);

  // ─── ランク・スコア ──────────────────────────────────────

  /// chapterId のベストランクを保存（S>A>B>C>D の順）
  static Future<void> saveBestRank(int chapterId, String rank) async {
    final key = 'rank_$chapterId';
    final current = _box.get(key, defaultValue: '') as String;
    const order = ['S', 'A', 'B', 'C', 'D'];
    final currentIdx = order.indexOf(current);
    final newIdx = order.indexOf(rank);
    if (currentIdx == -1 || newIdx < currentIdx) {
      await _box.put(key, rank);
    }
  }

  static String loadBestRank(int chapterId) =>
      _box.get('rank_$chapterId', defaultValue: '') as String;

  /// chapterId のベストスコアを保存
  static Future<void> saveBestScore(int chapterId, int score) async {
    final key = 'score_$chapterId';
    final current = _box.get(key, defaultValue: 0) as int;
    if (score > current) await _box.put(key, score);
  }

  static int loadBestScore(int chapterId) =>
      _box.get('score_$chapterId', defaultValue: 0) as int;

  // ─── 実績 ────────────────────────────────────────────────

  static List<String> loadUnlockedAchievements() {
    final raw = _box.get('achievements', defaultValue: <String>[]);
    return (raw as List).cast<String>();
  }

  static Future<void> unlockAchievement(String id) async {
    final list = loadUnlockedAchievements();
    if (!list.contains(id)) {
      list.add(id);
      await _box.put('achievements', list);
    }
  }

  static bool isAchievementUnlocked(String id) =>
      loadUnlockedAchievements().contains(id);

  // ─── ハードモード ─────────────────────────────────────────

  static bool loadHardMode() =>
      _box.get('hardMode', defaultValue: false) as bool;

  static Future<void> saveHardMode(bool v) => _box.put('hardMode', v);

  // ─── 正誤記録 ────────────────────────────────────────────

  /// バトルで回答した結果を記録する
  static void recordQuizResult(String quizId, int chapterId, bool correct) {
    // 章ごとの正解数・総数を更新（塔専用問題 chapterId=-1 は集計対象外）
    if (chapterId >= 0) {
      final correctKey = '$_keyChCorrect$chapterId';
      final totalKey   = '$_keyChTotal$chapterId';
      final currentCorrect = _box.get(correctKey, defaultValue: 0) as int;
      final currentTotal   = _box.get(totalKey,   defaultValue: 0) as int;
      _box.put(totalKey, currentTotal + 1);
      if (correct) {
        _box.put(correctKey, currentCorrect + 1);
      }
    }

    // 間違えた問題IDリストを更新
    final raw = _box.get(_keyWrongIds, defaultValue: <String>[]);
    final ids = List<String>.from(raw as List);
    if (correct) {
      ids.remove(quizId);
    } else {
      if (!ids.contains(quizId)) ids.add(quizId);
    }
    _box.put(_keyWrongIds, ids);
  }

  /// 章ごとの正解数・総数マップを返す (chapterId → [correct, total])
  static Map<int, List<int>> loadAllChapterStats() {
    final result = <int, List<int>>{};
    for (int i = 0; i <= 19; i++) {
      final c = _box.get('$_keyChCorrect$i', defaultValue: 0) as int;
      final t = _box.get('$_keyChTotal$i',   defaultValue: 0) as int;
      result[i] = [c, t];
    }
    return result;
  }

  /// 一度でも間違えた問題IDのリストを返す
  static List<String> loadWrongQuizIds() {
    final raw = _box.get(_keyWrongIds, defaultValue: <String>[]);
    return List<String>.from(raw as List);
  }

  // ─── 無限塔 ──────────────────────────────────────────────

  static int loadTowerBestFloor() =>
      _box.get(_keyTowerBest, defaultValue: 0) as int;

  static Future<void> saveTowerBestFloor(int floor) async {
    final current = loadTowerBestFloor();
    if (floor > current) await _box.put(_keyTowerBest, floor);
  }

  /// 無限塔での歴代最高コンボ数
  static int loadTowerBestCombo() =>
      _box.get(_keyTowerBestCombo, defaultValue: 0) as int;

  static Future<void> saveTowerBestCombo(int combo) async {
    if (combo > loadTowerBestCombo()) await _box.put(_keyTowerBestCombo, combo);
  }

  /// ノーミス（不正解0）でクリアした最高到達階
  static int loadTowerBestNoMissFloor() =>
      _box.get(_keyTowerBestNoMiss, defaultValue: 0) as int;

  static Future<void> saveTowerBestNoMissFloor(int floor) async {
    if (floor > loadTowerBestNoMissFloor()) {
      await _box.put(_keyTowerBestNoMiss, floor);
    }
  }

  /// 無限塔への挑戦回数
  static int loadTowerTotalRuns() =>
      _box.get(_keyTowerTotalRuns, defaultValue: 0) as int;

  static Future<void> incrementTowerTotalRuns() async {
    await _box.put(_keyTowerTotalRuns, loadTowerTotalRuns() + 1);
  }

  /// 無限塔での累計ボス撃破数（10階ごと）
  static int loadTowerBossDefeats() =>
      _box.get(_keyTowerBossDefeats, defaultValue: 0) as int;

  static Future<void> incrementTowerBossDefeats() async {
    await _box.put(_keyTowerBossDefeats, loadTowerBossDefeats() + 1);
  }
}
