import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../widgets/playing_card_chip.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_tile.dart';

class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final solverState = ref.watch(solverControllerProvider);
    final result = solverState.result;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis'),
        actions: [
          TextButton(
            onPressed: () => context.go('/editor'),
            child: const Text('Back to Editor'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionCard(
            title: result == null ? 'No result yet' : (result.canForceTarget ? 'Solvable' : 'Not Solvable'),
            subtitle: result == null
                ? 'Run the solver to see analysis.'
                : 'North-South can ${result.canForceTarget ? '' : 'not '}force the target.',
            child: result == null
                ? const Text('No solver output is available.')
                : Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      StatTile(label: 'Expected Tricks', value: '${result.maximumNorthSouthTricks}', icon: Icons.insights),
                      StatTile(label: 'Target', value: '${result.targetTricks}', icon: Icons.flag),
                      StatTile(label: 'Opening Move', value: result.bestOpeningMove?.card.label ?? '-', icon: Icons.play_arrow),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Optimal Line',
            child: result == null
                ? const Text('No principal variation available.')
                : Column(
                    children: result.principalVariation
                        .map(
                          (move) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                              child: Text(move.player.shortName),
                            ),
                            title: Text(move.card.label),
                            subtitle: Text(move.player.displayName),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Tree Snapshot',
            subtitle: 'A compact visualization of the principal variation.',
            child: result == null
                ? const Text('The tree view appears after solving.')
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: result.principalVariation
                        .map(
                          (move) => PlayingCardChip(
                            card: move.card,
                            compact: true,
                            selected: true,
                            onTap: () {},
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}