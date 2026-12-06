import 'package:flutter/material.dart';
import '../../models/card.dart';
import '../../models/completed_trick.dart';
import '../../models/game_state.dart';
import '../../models/move.dart';
import '../../models/puzzle.dart';

import '../../solver/play_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/trick_area_widget.dart';
import '../widgets/score_board_widget.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PuzzleDetailScreen — fully interactive double-dummy gameplay screen.
//
// • All four hands are visible (double-dummy)
// • User taps a card to play it — only legal cards respond
// • After every completed trick the DDS engine analyses both positions
//   and awards a ✦ Smart Play badge if both sides played perfectly
// • "Analyse Position" button runs full DDS solve on demand
// ─────────────────────────────────────────────────────────────────────────────

class PuzzleDetailScreen extends StatefulWidget {
  final Puzzle? puzzle;
  const PuzzleDetailScreen({super.key, required this.puzzle});

  @override
  State<PuzzleDetailScreen> createState() => _PuzzleDetailScreenState();
}

class _PuzzleDetailScreenState extends State<PuzzleDetailScreen>
    with TickerProviderStateMixin {
  late Puzzle _puzzle;
  late PlayEngine _engine;



  // Animation controllers
  late AnimationController _cardPlayController;
  late AnimationController _trickResolveController;

  @override
  void initState() {
    super.initState();
    _puzzle = widget.puzzle ?? PuzzleLibrary.all.first;
    _engine = PlayEngine(_puzzle);
    _engine.addListener(_onEngineChanged);

    _cardPlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _trickResolveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineChanged);
    _engine.dispose();
    _cardPlayController.dispose();
    _trickResolveController.dispose();
    super.dispose();
  }

  void _onEngineChanged() {
    if (mounted) setState(() {});
  }

  void _onCardTapped(String player, CardModel card) {
    if (_engine.playCard(player, card)) {
      _cardPlayController.forward(from: 0);
    }
  }



  void _resetPuzzle() {
    setState(() {
      _engine.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _engine.state;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // ── Main gameplay ─────────────────────────────────────────────────
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildInfoBanner(),
                      const SizedBox(height: 10),
                      _buildScoreRow(state),
                      const SizedBox(height: 12),
                      _buildBoardLayout(state),
                      const SizedBox(height: 8),
                      if (!_engine.isGameOver) _buildPlayerTurnIndicator(state),
                      if (!_engine.isGameOver && _engine.canUndo)
                        _buildUndoButton(),
                      const SizedBox(height: 12),
                      _buildTrickHistory(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // ── Game over overlay (matches user's screenshots exactly) ────────
          if (_engine.isGameOver) _buildGameOverOverlay(state),
        ],
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.surface,
      title: Text(
        _puzzle.title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
      actions: [
        if (_engine.isAnalysing)
          const Padding(
            padding: EdgeInsets.all(14),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.accent,
              ),
            ),
          ),
        IconButton(
          icon: const Icon(Icons.refresh, size: 20),
          tooltip: 'Reset',
          onPressed: _resetPuzzle,
        ),
      ],
    );
  }

  // ── Info banner ────────────────────────────────────────────────────────────

  Widget _buildInfoBanner() {
    final forced = _puzzle.forcedLead;
    return Column(
      children: [
        // Forced lead banner (gold) — only shown when a specific card is mandated
        if (forced != null && !_engine.isGameOver && _engine.trickHistory.isEmpty
            && _engine.state.currentTrick.plays.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0C040).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF0C040).withOpacity(0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline,
                    size: 14, color: Color(0xFFF0C040)),
                const SizedBox(width: 6),
                Text(
                  'Must open with  ${forced.rankLabel}${forced.suitSymbol}',
                  style: const TextStyle(
                    color: Color(0xFFF0C040),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        // Description
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            _puzzle.description,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  // ── Score row ──────────────────────────────────────────────────────────────

  Widget _buildScoreRow(GameState state) {
    return ScoreBoardWidget(
      nsTricks: state.nsTricks,
      ewTricks: state.ewTricks,
      targetTricks: _puzzle.targetTricks,
      totalTricks: _puzzle.totalTricks,
    );
  }

  // ── Board layout ───────────────────────────────────────────────────────────

  Widget _buildBoardLayout(GameState state) {
    Widget buildHand(String player, {bool compact = false}) {
      final isCurrentPlayer = state.currentPlayer == player;
      final hand = state.hands[player] ?? [];
      return _InteractiveHand(
        player: player,
        cards: hand,
        isCurrentPlayer: isCurrentPlayer && !_engine.isGameOver,
        legalMoves: isCurrentPlayer ? _engine.legalMoves : [],
        highlightedCard: null,
        onCardTapped: _onCardTapped,
        compact: compact,
      );
    }

    return Column(
      children: [
        // North
        buildHand('N'),
        const SizedBox(height: 8),

        // Middle row: West + Trick Area + East
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: buildHand('W', compact: true)),
            Expanded(
              flex: 2,
              child: TrickAreaWidget(
                trick: state.currentTrick,
                winnerPlayer: state.currentTrick.isComplete
                    ? state.currentTrick.winner(state.trumpSuit)?.player
                    : null,
              ),
            ),
            Expanded(child: buildHand('E', compact: true)),
          ],
        ),
        const SizedBox(height: 8),

        // South
        buildHand('S'),
      ],
    );
  }

  // ── Player turn ────────────────────────────────────────────────────────────

  Widget _buildPlayerTurnIndicator(GameState state) {
    final player = state.currentPlayer;
    final color = AppTheme.playerColor(player);
    final name = AppTheme.playerName(player);
    final isNS = {'N', 'S'}.contains(player);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$name to play',
          style: TextStyle(
              color: color, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            isNS ? 'NS' : 'EW',
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // ── Undo button ────────────────────────────────────────────────────────────

  Widget _buildUndoButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        onTap: () => setState(() => _engine.undoLastCard()),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.undo_rounded, size: 15, color: Colors.white60),
              SizedBox(width: 5),
              Text('Undo last card',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  // ── Game over ──────────────────────────────────────────────────────────────

  // ── Game Over Overlay (full-screen, matches screenshots) ──────────────────

  Widget _buildGameOverOverlay(GameState state) {
    // NS wins if they reach or exceed the target.
    // EW may blunder and give NS extra tricks — that's still a NS win.
    final nsWon = state.nsTricks >= _puzzle.targetTricks;

    // Smart Play: analyse only after DDS is done.
    // If still analysing → show "Analysing..." state.
    final bool? smartPlay = _engine.gameSmartPlay;
    final bool analysisComplete = smartPlay != null;

    // Background colour:
    //   Green  = NS hit their target tricks
    //   Red    = NS failed to reach the target
    // Smart Play is a bonus displayed separately — it does NOT gate the colour.
    final bgColor = nsWon
        ? const Color(0xFF2E7D32)   // dark green — target met
        : const Color(0xFFC62828);  // dark red   — target missed

    return Positioned.fill(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        color: bgColor,
        child: Column(
          children: [
            // ── Card table snapshot (top half) ────────────────────────────
            Expanded(
              child: _buildBoardLayout(state),
            ),

            // ── Result panel (bottom half, matches screenshot) ────────────
            Container(
              color: bgColor,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Timer row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your time',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${state.nsTricks + state.ewTricks} tricks played',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Score subtitle ────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'NS: ${state.nsTricks} trick${state.nsTricks == 1 ? '' : 's'}'
                      ' — target: ${_puzzle.targetTricks}   |   '
                      'EW: ${state.ewTricks} trick${state.ewTricks == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Two result columns ────────────────────────────────────
                  Row(
                    children: [
                      // N-S Tricks Won
                      Expanded(
                        child: _ResultColumn(
                          label: 'N-S Tricks Won\n${state.nsTricks}/${_puzzle.targetTricks}',
                          achieved: nsWon,
                          analysisComplete: true, // trick result is immediate
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 120,
                        color: Colors.white24,
                      ),
                      // Smart Play badge (independent of nsWon)
                      Expanded(
                        child: _ResultColumn(
                          label: 'Smart Play\n(NS Only)',
                          achieved: analysisComplete ? (smartPlay == true) : null,
                          analysisComplete: analysisComplete,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Replay / Next buttons ─────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            _resetPuzzle();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            'REPLAY',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 44,
                        color: Colors.white24,
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            'NEXT',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  // ── Analysis result ────────────────────────────────────────────────────────

  // Removed Analysis Result Widget

  // ── Trick history ──────────────────────────────────────────────────────────

  Widget _buildTrickHistory() {
    if (_engine.trickHistory.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Trick History',
          style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13),
        ),
        const SizedBox(height: 8),
        ..._engine.trickHistory.asMap().entries.map((e) {
          return _TrickHistoryRow(
            trickNumber: e.key + 1,
            trick: e.value,
          );
        }),
      ],
    );
  }


}

// ─────────────────────────────────────────────────────────────────────────────
// _ResultColumn — one column in the game-over result panel (screenshot match)
// Shows a label, a large ✓ or ✗, and a "Analysing..." spinner while waiting.
// ─────────────────────────────────────────────────────────────────────────────

class _ResultColumn extends StatelessWidget {
  /// Two-line label (e.g. "N-S\nTricks Won").
  final String label;

  /// null = analysis still pending, true = achieved, false = not achieved.
  final bool? achieved;

  /// Whether DDS analysis has completed yet.
  final bool analysisComplete;

  const _ResultColumn({
    required this.label,
    required this.achieved,
    required this.analysisComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 16),
        if (!analysisComplete)
          // Still running DDS — show spinner
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: Colors.white60,
              strokeWidth: 3,
            ),
          )
        else
          // Show bold ✓ or ✗
          Text(
            achieved == true ? '✓' : '✗',
            style: TextStyle(
              color: Colors.white,
              fontSize: 52,
              fontWeight: FontWeight.bold,
              height: 1,
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _InteractiveHand — tappable hand widget with legal-move highlighting
// ─────────────────────────────────────────────────────────────────────────────

class _InteractiveHand extends StatelessWidget {
  final String player;
  final List<CardModel> cards;
  final bool isCurrentPlayer;
  final List<Move> legalMoves;
  final CardModel? highlightedCard;
  final void Function(String player, CardModel card) onCardTapped;
  final bool compact;

  const _InteractiveHand({
    required this.player,
    required this.cards,
    required this.isCurrentPlayer,
    required this.legalMoves,
    this.highlightedCard,
    required this.onCardTapped,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return _emptySlot();
    }

    final legalCards = legalMoves.map((m) => m.card).toSet();
    final color = AppTheme.playerColor(player);
    final name = AppTheme.playerName(player);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Player label
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isCurrentPlayer) ...[
              Container(
                width: 6,
                height: 6,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              name,
              style: TextStyle(
                color: isCurrentPlayer ? color : AppTheme.textSecondary,
                fontSize: compact ? 10 : 11,
                fontWeight: isCurrentPlayer
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: compact ? 2 : 4,
          runSpacing: 2,
          children: cards.map((card) {
            final isLegal =
                isCurrentPlayer && legalCards.contains(card);
            final isHighlighted = card == highlightedCard;
            return _InteractiveCardTile(
              card: card,
              isLegal: isLegal,
              isHighlighted: isHighlighted,
              compact: compact,
              onTap:
                  isLegal ? () => onCardTapped(player, card) : null,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _emptySlot() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppTheme.playerName(player),
          style: const TextStyle(
              color: AppTheme.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Container(
          width: 44,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white10),
          ),
          child: const Center(
            child: Icon(Icons.check, color: Colors.white24, size: 14),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _InteractiveCardTile extends StatefulWidget {
  final CardModel card;
  final bool isLegal;
  final bool isHighlighted;
  final bool compact;
  final VoidCallback? onTap;

  const _InteractiveCardTile({
    required this.card,
    required this.isLegal,
    required this.isHighlighted,
    required this.compact,
    this.onTap,
  });

  @override
  State<_InteractiveCardTile> createState() => _InteractiveCardTileState();
}

class _InteractiveCardTileState extends State<_InteractiveCardTile>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final suitColor = AppTheme.suitColor(widget.card.suit);
    final dim = !widget.isLegal && widget.onTap == null;

    Color borderColor;
    Color bgColor;

    if (widget.isHighlighted && widget.isLegal) {
      borderColor = AppTheme.accent;
      bgColor = AppTheme.accent.withOpacity(0.12);
    } else if (widget.isLegal && _hovered) {
      borderColor = suitColor.withOpacity(0.8);
      bgColor = suitColor.withOpacity(0.12);
    } else if (widget.isLegal) {
      borderColor = suitColor.withOpacity(0.5);
      bgColor = Colors.white;
    } else {
      borderColor = Colors.white10;
      bgColor = Colors.white.withOpacity(0.06);
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.all(1),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 5 : 7,
            vertical: widget.compact ? 3 : 5,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(widget.compact ? 4 : 6),
            border: Border.all(
              color: widget.isHighlighted
                  ? AppTheme.accent
                  : borderColor,
              width: widget.isHighlighted ? 2 : 1,
            ),
            boxShadow: widget.isLegal && _hovered
                ? [
                    BoxShadow(
                      color: suitColor.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Opacity(
            opacity: dim ? 0.55 : 1.0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.card.rankLabel,
                  style: TextStyle(
                    color: suitColor,
                    fontSize: widget.compact ? 11 : 14,
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                  ),
                ),
                Text(
                  widget.card.suitSymbol,
                  style: TextStyle(
                    color: suitColor,
                    fontSize: widget.compact ? 10 : 12,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _TrickHistoryRow — shows one completed trick with Smart Play badge
// ─────────────────────────────────────────────────────────────────────────────

class _TrickHistoryRow extends StatelessWidget {
  final int trickNumber;
  final CompletedTrick trick;

  const _TrickHistoryRow({
    required this.trickNumber,
    required this.trick,
  });

  @override
  Widget build(BuildContext context) {
    final winnerColor = AppTheme.playerColor(trick.winner);
    final isSmartPlay = trick.wasSmartPlay;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSmartPlay == true
              ? AppTheme.accent.withOpacity(0.4)
              : Colors.white10,
        ),
      ),
      child: Row(
        children: [
          // Trick number
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$trickNumber',
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Moves
          Expanded(
            child: Wrap(
              spacing: 4,
              children: trick.moves.map((m) {
                final pc = AppTheme.playerColor(m.player);
                final sc = AppTheme.suitColor(m.card.suit);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${m.player}:',
                      style: TextStyle(
                          color: pc,
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        m.card.shortLabel,
                        style: TextStyle(
                            color: sc,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),

          // Winner
          Text(
            trick.winner,
            style: TextStyle(
                color: winnerColor,
                fontSize: 11,
                fontWeight: FontWeight.bold),
          ),

          const SizedBox(width: 8),

          // Smart Play badge
          if (isSmartPlay == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.accent.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.star, color: AppTheme.accent, size: 10),
                  SizedBox(width: 3),
                  Text(
                    'Smart Play',
                    style: TextStyle(
                        color: AppTheme.accent,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )
          else if (isSmartPlay == null)
            const SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                  strokeWidth: 1.5, color: Colors.white24),
            ),
        ],
      ),
    );
  }
}
