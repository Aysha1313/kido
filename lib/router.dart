import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/analysis_screen/analysis_screen.dart';
import 'features/home/home_screen.dart';
import 'features/puzzle_editor/puzzle_editor_screen.dart';
import 'features/solver_screen/solver_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/editor',
        builder: (context, state) => const PuzzleEditorScreen(),
      ),
      GoRoute(
        path: '/solver',
        builder: (context, state) => const SolverScreen(),
      ),
      GoRoute(
        path: '/analysis',
        builder: (context, state) => const AnalysisScreen(),
      ),
    ],
  );
});