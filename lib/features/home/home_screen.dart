import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/puzzle_snapshot.dart';
import '../../core/providers.dart';
import '../../widgets/section_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentPuzzles = ref.watch(recentPuzzlesProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6F0E3), Color(0xFFE2EFEA), Color(0xFFF7D7A7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Double Dummy Solver',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Build trick-taking puzzles, validate positions, and solve them with perfect play.',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.black87,
                    ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(puzzleEditorControllerProvider.notifier).reset();
                      context.go('/editor');
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Create Puzzle'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      context.go('/editor');
                    },
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Load Puzzle'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionCard(
                title: 'How it works',
                subtitle: 'Everything is visible, so the solver can search the full tree.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: const [
                    _FeatureChip(label: 'All cards visible'),
                    _FeatureChip(label: 'Perfect information'),
                    _FeatureChip(label: 'Alpha-beta pruning'),
                    _FeatureChip(label: 'Transposition table'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SectionCard(
                title: 'Recent Puzzles',
                child: recentPuzzles.when(
                  data: (snapshots) {
                    if (snapshots.isEmpty) {
                      return const Text('No saved puzzles yet. Create one to get started.');
                    }

                    return Column(
                      children: snapshots
                          .map(
                            (snapshot) => _RecentPuzzleTile(
                              snapshot: snapshot,
                              onTap: () {
                                ref.read(puzzleEditorControllerProvider.notifier).loadSnapshot(snapshot);
                                context.go('/editor');
                              },
                            ),
                          )
                          .toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stackTrace) => Text('Unable to load recent puzzles: $error'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label),
    );
  }
}

class _RecentPuzzleTile extends StatelessWidget {
  const _RecentPuzzleTile({required this.snapshot, required this.onTap});

  final PuzzleSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(snapshot.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(snapshot.notes.isEmpty ? 'No notes' : snapshot.notes),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}