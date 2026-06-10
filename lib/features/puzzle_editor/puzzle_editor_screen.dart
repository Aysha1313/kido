import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/card.dart' as game;
import '../../core/models/player.dart';
import '../../core/models/puzzle_snapshot.dart';
import '../../core/providers.dart';
import '../../services/puzzle_storage_service.dart';
import '../../widgets/playing_card_chip.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_tile.dart';

class PuzzleEditorScreen extends ConsumerStatefulWidget {
  const PuzzleEditorScreen({super.key});

  @override
  ConsumerState<PuzzleEditorScreen> createState() => _PuzzleEditorScreenState();
}

class _PuzzleEditorScreenState extends ConsumerState<PuzzleEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final editor = ref.read(puzzleEditorControllerProvider);
    _titleController = TextEditingController(text: editor.title);
    _notesController = TextEditingController(text: editor.notes);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(puzzleEditorControllerProvider);
    final controller = ref.read(puzzleEditorControllerProvider.notifier);
    final gameState = editor.gameState;
    final selectedPlayer = Player.values[editor.selectedPlayerIndex];

    if (_titleController.text != editor.title) {
      _titleController.text = editor.title;
    }
    if (_notesController.text != editor.notes) {
      _notesController.text = editor.notes;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Puzzle Editor'),
        actions: [
          TextButton.icon(
            onPressed: editor.validation.isValid
                ? () async {
                    await _savePuzzle(context, ref, editor.title, editor.notes, editor.gameState);
                  }
                : null,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionCard(
            title: 'Puzzle Details',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Puzzle title'),
                  onChanged: controller.setTitle,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  minLines: 2,
                  maxLines: 4,
                  onChanged: controller.setNotes,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    DropdownButton<Player>(
                      value: gameState.leader,
                      items: Player.values
                          .map((player) => DropdownMenuItem(value: player, child: Text(player.displayName)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          controller.setLeader(value);
                        }
                      },
                    ),
                    DropdownButton<int>(
                      value: gameState.targetTricks,
                      items: List.generate(
                        14,
                        (index) => DropdownMenuItem(value: index, child: Text('$index target tricks')),
                      ),
                      onChanged: (value) {
                        if (value != null) {
                          controller.setTargetTricks(value);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Assign Cards',
            subtitle: 'Tap a player, then tap cards to move them between hands.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: Player.values.map((player) {
                    final isSelected = player == selectedPlayer;
                    return ChoiceChip(
                      label: Text(player.displayName),
                      selected: isSelected,
                      onSelected: (_) => controller.selectPlayer(player),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: game.Card.deck.map((card) {
                    return PlayingCardChip(
                      card: card,
                      selected: _cardBelongsToPlayer(gameState, selectedPlayer, card.index),
                      onTap: () => controller.assignCard(card),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Hands',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = width > 900 ? 2 : 1;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: Player.values.map((player) {
                    final cards = gameState.cardsFor(player);
                    return SizedBox(
                      width: columns == 2 ? (width - 16) / 2 : width,
                      child: _HandPanel(
                        player: player,
                        cards: cards,
                        onCardTap: (card) => controller.removeCard(card),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Validation',
            child: editor.validation.isValid
                ? const Text('Position is valid and ready to solve.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: editor.validation.issues
                        .map((issue) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text('• $issue'),
                            ))
                        .toList(),
                  ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Quick Stats',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                StatTile(label: 'Leader', value: gameState.leader.displayName, icon: Icons.navigation),
                StatTile(label: 'Current Turn', value: gameState.currentPlayer.displayName, icon: Icons.person),
                StatTile(label: 'Cards Remaining', value: '${gameState.cardsRemaining}', icon: Icons.style),
                StatTile(label: 'Target Tricks', value: '${gameState.targetTricks}', icon: Icons.flag),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: editor.validation.isValid
                      ? () {
                          context.go('/solver');
                        }
                      : null,
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('Solve'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: controller.reset,
                child: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _cardBelongsToPlayer(GameState state, Player player, int cardIndex) {
    return state.handMask(player) & (1 << cardIndex) != 0;
  }

  Future<void> _savePuzzle(
    BuildContext context,
    WidgetRef ref,
    String title,
    String notes,
    GameState state,
  ) async {
    final snapshot = PuzzleSnapshot(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: title,
      notes: notes,
      state: state,
      createdAt: DateTime.now(),
    );
    await ref.read(puzzleStorageServiceProvider).saveSnapshot(snapshot);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Puzzle saved')));
    }
  }
}

class _HandPanel extends StatelessWidget {
  const _HandPanel({required this.player, required this.cards, required this.onCardTap});

  final Player player;
  final List<game.Card> cards;
  final ValueChanged<game.Card> onCardTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${player.displayName} (${cards.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cards
                .map(
                  (card) => PlayingCardChip(
                    card: card,
                    compact: true,
                    selected: true,
                    onTap: () => onCardTap(card),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}