import '../../core/constants/app_constants.dart';

/// プレイヤーデータ
class Player {
  final int hp;
  final int maxHp;
  final int sp;
  final int maxSp;
  final int level;
  final int exp;
  final int expToNextLevel;
  final List<String> learnedConcepts; // 習得済み概念ID一覧
  final List<String> equippedSkills;  // 装備中スキルID一覧（最大3つ）

  const Player({
    required this.hp,
    required this.maxHp,
    required this.sp,
    required this.maxSp,
    required this.level,
    required this.exp,
    required this.expToNextLevel,
    required this.learnedConcepts,
    required this.equippedSkills,
  });

  factory Player.initial() => const Player(
        hp: AppConstants.playerMaxHp,
        maxHp: AppConstants.playerMaxHp,
        sp: AppConstants.playerMaxSp,
        maxSp: AppConstants.playerMaxSp,
        level: 1,
        exp: 0,
        expToNextLevel: 100,
        learnedConcepts: [],
        equippedSkills: [],
      );

  Player copyWith({
    int? hp,
    int? sp,
    int? level,
    int? exp,
    int? expToNextLevel,
    List<String>? learnedConcepts,
    List<String>? equippedSkills,
  }) =>
      Player(
        hp: hp ?? this.hp,
        maxHp: maxHp,
        sp: sp ?? this.sp,
        maxSp: maxSp,
        level: level ?? this.level,
        exp: exp ?? this.exp,
        expToNextLevel: expToNextLevel ?? this.expToNextLevel,
        learnedConcepts: learnedConcepts ?? this.learnedConcepts,
        equippedSkills: equippedSkills ?? this.equippedSkills,
      );
}
