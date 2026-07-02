import 'package:flutter/material.dart';
import '../../models/card.dart';
import '../../models/puzzle.dart';
import '../theme/app_theme.dart';
import '../../database/database_helper.dart';

/// Screen for building a custom puzzle by assigning cards to players.
class CustomPuzzleBuilderScreen extends StatefulWidget {
  const CustomPuzzleBuilderScreen({super.key});

  @override
  State<CustomPuzzleBuilderScreen> createState() =>
      _CustomPuzzleBuilderScreenState();
}

class _CustomPuzzleBuilderScreenState
    extends State<CustomPuzzleBuilderScreen> {
  // Per-player card selections
  final Map<String, List<CardModel>> _hands = {
    'N': [],
    'E': [],
    'S': [],
    'W': [],
  };

  final TextEditingController _titleController = TextEditingController(text: 'My Custom Puzzle');
  final TextEditingController _levelController = TextEditingController(text: '1');
  final TextEditingController _puzzleNumberController = TextEditingController(text: '1');

  @override
  void dispose() {
    _titleController.dispose();
    _levelController.dispose();
    _puzzleNumberController.dispose();
    super.dispose();
  }

  String _leader = 'N';
  int _targetTricks = 1;
  String? _error;
  /// When not null, this specific card is the mandatory first card played.
  CardModel? _forcedLead;
  /// Whether admin chose "Specific Card" mode for the opening lead.
  bool _useSpecificLead = false;

  List<CardModel> get _allAssigned =>
      _hands.values.expand((h) => h).toList();

  List<CardModel> get _unassigned {
    return allCards
        .where((c) => !_allAssigned.contains(c))
        .toList();
  }

  String? _selectedPlayer = 'N';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Puzzle Builder'),
        actions: [
          TextButton(
            onPressed: _validateAndSave,
            child: const Text('Publish →',
                style: TextStyle(color: AppTheme.accent)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSettings(),
            const SizedBox(height: 16),
            _buildHandAssignment(),
            const SizedBox(height: 16),
            _buildCardPicker(),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: AppTheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _validateAndSave,
                icon: const Icon(Icons.publish),
                label: const Text('Publish & Save Puzzle'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettings() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Settings',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: const InputDecoration(
              labelText: 'Puzzle Name',
              labelStyle: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              isDense: true,
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.accent)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _levelController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                  decoration: const InputDecoration(
                    labelText: 'Level',
                    labelStyle: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                    isDense: true,
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.accent)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _puzzleNumberController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                  decoration: const InputDecoration(
                    labelText: 'Puzzle Index',
                    labelStyle: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                    isDense: true,
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.accent)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ── Leader / First Player ────────────────────────────────────────
          const Text('Opening Lead:',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Direction chips: N E S W
              ...['N', 'E', 'S', 'W'].map((p) => ChoiceChip(
                    label: Text(AppTheme.playerName(p)),
                    selected: !_useSpecificLead && _leader == p,
                    selectedColor: AppTheme.playerColor(p),
                    labelStyle: TextStyle(
                      color: (!_useSpecificLead && _leader == p)
                          ? Colors.white
                          : AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() {
                      _leader = p;
                      _useSpecificLead = false;
                      _forcedLead = null;
                    }),
                  )),
              // "Specific Card" chip
              ChoiceChip(
                label: Text(_useSpecificLead && _forcedLead != null
                    ? '🃏 ${_forcedLead!.rankLabel}${_forcedLead!.suitSymbol}'
                    : '🃏 Specific Card'),
                selected: _useSpecificLead,
                selectedColor: const Color(0xFFF0C040).withOpacity(0.3),
                labelStyle: TextStyle(
                  color: _useSpecificLead
                      ? const Color(0xFFF0C040)
                      : AppTheme.textSecondary,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() {
                  _useSpecificLead = true;
                }),
              ),
            ],
          ),
          // Card picker for specific lead (shown only in specific-card mode)
          if (_useSpecificLead) ..._buildForcedLeadPicker(),
          const SizedBox(height: 10),
          // ── NS Target ────────────────────────────────────────────────────
          Row(
            children: [
              const Text('NS Target (exact):',
                  style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(width: 8),
              Slider(
                value: _targetTricks.toDouble(),
                min: 1,
                max: 13,
                divisions: 12,
                activeColor: AppTheme.accent,
                label: _targetTricks.toString(),
                onChanged: (v) =>
                    setState(() => _targetTricks = v.round()),
              ),
              Text(
                '$_targetTricks trick${_targetTricks == 1 ? '' : 's'}',
                style: const TextStyle(
                    color: AppTheme.accent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Inline suit-by-suit card picker for choosing the forced opening lead.
  List<Widget> _buildForcedLeadPicker() {
    const suits = ['S', 'H', 'D', 'C'];
    const symbols = {'S': '♠', 'H': '♥', 'D': '♦', 'C': '♣'};
    return [
      const SizedBox(height: 10),
      const Text('Pick the forced opening card:',
          style: TextStyle(color: Colors.white54, fontSize: 11)),
      const SizedBox(height: 6),
      ...suits.map((suit) {
        final suitColor = AppTheme.suitColor(suit);
        // All 13 ranks for this suit
        final suitCards = allCards.where((c) => c.suit == suit).toList()
          ..sort((a, b) => b.rank.compareTo(a.rank)); // A K Q J T 9 ... 2
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(symbols[suit]!,
                    style: TextStyle(
                        color: suitColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: suitCards.map((c) {
                    final isSelected = _forcedLead == c;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _forcedLead = c;
                        // Auto-set leader to whoever holds this card (if assigned)
                        for (final entry in _hands.entries) {
                          if (entry.value.contains(c)) {
                            _leader = entry.key;
                            break;
                          }
                        }
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? suitColor.withOpacity(0.25)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: isSelected
                                  ? suitColor
                                  : suitColor.withOpacity(0.3),
                              width: isSelected ? 2 : 1),
                        ),
                        child: Text(
                          c.rankLabel,
                          style: TextStyle(
                              color: suitColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      }),
    ];
  }


  Widget _buildHandAssignment() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Assign cards to players',
            style: TextStyle(
                color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Tap a player to select, then pick cards below. Tap an assigned card to remove it.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(height: 10),
        Row(
          children: ['N', 'E', 'S', 'W'].map((p) {
            final color = AppTheme.playerColor(p);
            final selected = _selectedPlayer == p;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPlayer = p),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withOpacity(0.2)
                        : AppTheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? color : Colors.white12,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppTheme.playerName(p),
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      const SizedBox(height: 4),
                      if (_hands[p]!.isEmpty)
                        const Text('no cards',
                            style: TextStyle(
                                color: Colors.white24, fontSize: 9))
                      else
                        Wrap(
                          spacing: 3,
                          runSpacing: 3,
                          children: _hands[p]!.map((c) {
                            final sc = AppTheme.suitColor(c.suit);
                            return GestureDetector(
                              onTap: selected
                                  ? () => _removeCard(p, c)
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? sc.withOpacity(0.15)
                                      : Colors.white10,
                                  borderRadius:
                                      BorderRadius.circular(3),
                                  border: Border.all(
                                      color: selected
                                          ? sc.withOpacity(0.5)
                                          : Colors.white12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(c.shortLabel,
                                        style: TextStyle(
                                            color: sc,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold)),
                                    if (selected) ...[
                                      const SizedBox(width: 2),
                                      Icon(Icons.close,
                                          size: 8,
                                          color: sc.withOpacity(0.7)),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCardPicker() {
    final unassigned = _unassigned;
    final suits = ['S', 'H', 'D', 'C'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Add to ${AppTheme.playerName(_selectedPlayer ?? 'N')}:',
              style: const TextStyle(
                  color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (_selectedPlayer != null &&
                _hands[_selectedPlayer!]!.isNotEmpty)
              TextButton(
                onPressed: () => setState(
                    () => _hands[_selectedPlayer!] = []),
                child: const Text('Clear',
                    style: TextStyle(color: AppTheme.error, fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ...suits.map((suit) {
          final suitCards = unassigned
              .where((c) => c.suit == suit)
              .toList();
          if (suitCards.isEmpty) return const SizedBox.shrink();
          final suitColor = AppTheme.suitColor(suit);
          final symbols = {'S': '♠', 'H': '♥', 'D': '♦', 'C': '♣'};
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(symbols[suit]!,
                      style: TextStyle(
                          color: suitColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: suitCards.map((c) {
                      return GestureDetector(
                        onTap: () => _addCard(c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                                color: suitColor.withOpacity(0.4)),
                          ),
                          child: Text(
                            c.rankLabel,
                            style: TextStyle(
                                color: suitColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _addCard(CardModel card) {
    if (_selectedPlayer == null) return;
    setState(() {
      _hands[_selectedPlayer!]!.add(card);
    });
  }

  void _removeCard(String player, CardModel card) {
    setState(() {
      _hands[player]!.remove(card);
    });
  }

  void _validateAndSave() {
    // Check equal hand sizes
    final sizes = _hands.values.map((h) => h.length).toSet();
    if (sizes.contains(0)) {
      setState(
          () => _error = 'All players must have at least 1 card.');
      return;
    }
    if (sizes.length > 1) {
      setState(() => _error = 'All players must have equal number of cards.');
      return;
    }

    final handSize = sizes.first;
    if (_targetTricks > handSize) {
      setState(() =>
          _error = 'Target ($_targetTricks) cannot exceed hand size ($handSize).');
      return;
    }

    setState(() => _error = null);
    
    final title = _titleController.text.trim();
    final level = int.tryParse(_levelController.text.trim()) ?? 1;
    final puzzleNum = int.tryParse(_puzzleNumberController.text.trim()) ?? 1;

    final puzzle = Puzzle(
      id: 'level${level}_puzzle$puzzleNum',
      title: title.isEmpty ? 'Level $level Puzzle $puzzleNum' : title,
      description:
          'Start ${AppTheme.playerName(_leader)}, win $_targetTricks tricks for N-S',
      northHand: List<CardModel>.from(_hands['N']!),
      eastHand: List<CardModel>.from(_hands['E']!),
      southHand: List<CardModel>.from(_hands['S']!),
      westHand: List<CardModel>.from(_hands['W']!),
      leader: _leader,
      targetTricks: _targetTricks,
      level: level,
      puzzleNumber: puzzleNum,
    );

    DatabaseHelper.instance.insertPuzzle(puzzle).then((_) {
      if (mounted) {
        Navigator.pop(context, true); // Pop back to list screen, passing true to refresh
      }
    });
  }

  int get targetTricks => _targetTricks;
}
