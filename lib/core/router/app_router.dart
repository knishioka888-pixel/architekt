import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/title/presentation/title_screen.dart';
import '../../features/world_map/presentation/world_map_screen.dart';
import '../../features/battle/presentation/battle_screen.dart';
import '../../features/result/presentation/result_screen.dart';
import '../../features/java_note/presentation/java_note_screen.dart';
import '../../features/skill/presentation/skill_screen.dart';
import '../../features/story/presentation/story_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/achievements/presentation/achievements_screen.dart';
import '../../features/infinite_tower/presentation/infinite_tower_screen.dart';
import '../../features/weakness/presentation/weakness_screen.dart';
import '../../features/analysis/presentation/analysis_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const TitleScreen(),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) => const WorldMapScreen(),
      ),
      GoRoute(
        path: '/battle/:chapterId',
        builder: (context, state) {
          final chapterId = int.parse(state.pathParameters['chapterId']!);
          return BattleScreen(chapterId: chapterId);
        },
      ),
      GoRoute(
        path: '/story/:chapterId',
        builder: (context, state) {
          final chapterId = int.parse(state.pathParameters['chapterId']!);
          return StoryScreen(chapterId: chapterId);
        },
      ),
      GoRoute(
        path: '/story/:chapterId/clear',
        builder: (context, state) {
          final chapterId = int.parse(state.pathParameters['chapterId']!);
          return StoryScreen(chapterId: chapterId, isClear: true);
        },
      ),
      GoRoute(
        path: '/result',
        builder: (context, state) => const ResultScreen(),
      ),
      GoRoute(
        path: '/note',
        builder: (context, state) => const JavaNoteScreen(),
      ),
      GoRoute(
        path: '/skill',
        builder: (context, state) => const SkillScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/achievements',
        builder: (context, state) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/tower',
        builder: (context, state) => const InfiniteTowerScreen(),
      ),
      GoRoute(
        path: '/weakness',
        builder: (context, state) => const WeaknessScreen(),
      ),
      GoRoute(
        path: '/analysis',
        builder: (context, state) => const AnalysisScreen(),
      ),
    ],
  );
});
