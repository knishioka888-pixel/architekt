import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/save_service.dart';

// テストプレイ用：全CHアンロック。本番前に false に戻す
const _kTestPlay = true;

/// チャプタークリア進捗
class ProgressState {
  final Set<int> clearedChapters;
  final int currentChapterId;

  const ProgressState({
    required this.clearedChapters,
    required this.currentChapterId,
  });

  bool isCleared(int id) => clearedChapters.contains(id);

  /// 次のチャプターが解放されているか（前のチャプターをクリアしていれば解放）
  bool isUnlocked(int id) {
    if (id == 0) return true;
    return clearedChapters.contains(id - 1);
  }

  ProgressState copyWith({
    Set<int>? clearedChapters,
    int? currentChapterId,
  }) =>
      ProgressState(
        clearedChapters: clearedChapters ?? this.clearedChapters,
        currentChapterId: currentChapterId ?? this.currentChapterId,
      );
}

class ProgressNotifier extends Notifier<ProgressState> {
  @override
  ProgressState build() {
    if (_kTestPlay) {
      return ProgressState(
        clearedChapters: {for (int i = 0; i <= 19; i++) i},
        currentChapterId: 19,
      );
    }
    return SaveService.loadProgress();
  }

  Future<void> clearChapter(int chapterId) async {
    final newCleared = {...state.clearedChapters, chapterId};
    state = state.copyWith(
      clearedChapters: newCleared,
      currentChapterId: chapterId + 1,
    );
    await SaveService.saveProgress(state);
  }
}

final progressProvider =
    NotifierProvider<ProgressNotifier, ProgressState>(ProgressNotifier.new);
