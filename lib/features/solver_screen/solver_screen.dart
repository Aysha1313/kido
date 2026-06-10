import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_tile.dart';

class SolverScreen extends ConsumerStatefulWidget {
  const SolverScreen({super.key});

  @override
  ConsumerState<SolverScreen> createState() => _SolverScreenState();
}

class _SolverScreenState extends ConsumerState<SolverScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final puzzle = ref.read(puzzleEditorControllerProvider).gameState;
      ref.read(solverControllerProvider.notifier).solve(puzzle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final solverState = ref.watch(solverControllerProvider);
    final puzzle = ref.watch(puzzleEditorControllerProvider).gameState;

    ref.listen(solverControllerProvider, (previous, next) {
      if (next.result != null && mounted) {
        context.go('/analysis');
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Solving Puzzle'),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(solverControllerProvider.notifier).cancel();
              context.pop();
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionCard(
            title: solverState.isRunning ? 'Running analysis' : 'Analysis complete',
            subtitle: solverState.isRunning
                ? 'Searching the full double dummy tree with alpha-beta pruning.'
                : 'The solver has produced an optimal line of play.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (solverState.isRunning) const LinearProgressIndicator(),
                if (solverState.errorMessage != null) ...[
                  Text('Error: ${solverState.errorMessage}'),
                ] else if (solverState.result == null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ] else ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      StatTile(label: 'Cards', value: '${puzzle.cardsRemaining}', icon: Icons.style),
                      StatTile(label: 'Target', value: '${puzzle.targetTricks}', icon: Icons.flag),
                      StatTile(label: 'Best', value: solverState.result!.bestOpeningMove?.card.label ?? '-', icon: Icons.rocket_launch),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Search Stats',
            child: solverState.result == null
                ? const Text('Statistics will appear once the search completes.')
                : Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      StatTile(label: 'Nodes', value: '${solverState.result!.nodesExplored}', icon: Icons.numbers),
                      StatTile(label: 'Cache Hits', value: '${solverState.result!.cacheHits}', icon: Icons.memory),
                      StatTile(label: 'Time', value: solverState.result!.elapsed.toString(), icon: Icons.timer),
                      StatTile(
                        label: 'Table Size',
                        value: '${solverState.result!.transpositionTableSize}',
                        icon: Icons.dataset,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: solverState.result == null
                ? null
                : () {
                    context.go('/analysis');
                  },
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('View Analysis'),
          ),
        ],
      ),
    );
  }
}