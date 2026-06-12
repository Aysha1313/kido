import 'package:flutter/material.dart';
import '../../models/move.dart';
import '../../models/card.dart';
import '../theme/app_theme.dart';
import 'card_widget.dart';

class SolutionPanelWidget extends StatelessWidget {
  final bool isSolvable;
  final int nsTricks;
  final int ewTricks;
  final Move? bestMove;
  final List<Move> optimalLine;
  final int nodesSearched;
  final int cacheHits;
  final bool isLoading;

  const SolutionPanelWidget({
    super.key,
    required this.isSolvable,
    required this.nsTricks,
    required this.ewTricks,
    required this.bestMove,
    required this.optimalLine,
    required this.nodesSearched,
    required this.cacheHits,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.accent),
            SizedBox(height: 12),
            Text('Solving…', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ResultBanner(isSolvable: isSolvable, nsTricks: nsTricks),
          const SizedBox(height: 16),
          if (bestMove != null) ...[
            _BestMoveCard(move: bestMove!),
            const SizedBox(height: 16),
          ],
          _OptimalLine(moves: optimalLine),
          const SizedBox(height: 16),
          _StatsRow(nodes: nodesSearched, cache: cacheHits),
        ],
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  final bool isSolvable;
  final int nsTricks;

  const _ResultBanner({required this.isSolvable, required this.nsTricks});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (isSolvable ? AppTheme.success : AppTheme.error)
            .withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSolvable ? AppTheme.success : AppTheme.error,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Icon(
            isSolvable ? Icons.check_circle : Icons.cancel,
            color: isSolvable ? AppTheme.success : AppTheme.error,
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            isSolvable ? 'SOLVABLE ✓' : 'NOT ACHIEVABLE ✗',
            style: TextStyle(
              color: isSolvable ? AppTheme.success : AppTheme.error,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'NS achieves $nsTricks trick${nsTricks == 1 ? '' : 's'} under optimal play.',
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _BestMoveCard extends StatelessWidget {
  final Move move;
  const _BestMoveCard({required this.move});

  @override
  Widget build(BuildContext context) {
    final pColor = AppTheme.playerColor(move.player);
    final pName = AppTheme.playerName(move.player);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pColor.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.star, color: AppTheme.accent, size: 20),
          const SizedBox(width: 10),
          Text(
            'Best Opening Move',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 13),
          ),
          const Spacer(),
          Text(
            '$pName → ',
            style: TextStyle(
                color: pColor, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          CardBadge(card: move.card),
        ],
      ),
    );
  }
}

class _OptimalLine extends StatelessWidget {
  final List<Move> moves;
  const _OptimalLine({required this.moves});

  @override
  Widget build(BuildContext context) {
    if (moves.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Optimal Play Sequence',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        // Group moves into tricks (4 per row)
        ...List.generate((moves.length / 4).ceil(), (trickIdx) {
          final start = trickIdx * 4;
          final end = (start + 4).clamp(0, moves.length);
          final trickMoves = moves.sublist(start, end);
          return _TrickRow(
              trickNumber: trickIdx + 1, moves: trickMoves);
        }),
      ],
    );
  }
}

class _TrickRow extends StatelessWidget {
  final int trickNumber;
  final List<Move> moves;
  const _TrickRow({required this.trickNumber, required this.moves});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                trickNumber.toString(),
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 10),
          ...moves.expand((m) => [
                _MoveChip(move: m),
                if (m != moves.last)
                  const Icon(Icons.arrow_right,
                      color: Colors.white24, size: 16),
              ]),
        ],
      ),
    );
  }
}

class _MoveChip extends StatelessWidget {
  final Move move;
  const _MoveChip({required this.move});

  @override
  Widget build(BuildContext context) {
    final pColor = AppTheme.playerColor(move.player);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${move.player}:',
          style: TextStyle(
              color: pColor, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 2),
        CardBadge(card: move.card, small: true),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int nodes;
  final int cache;
  const _StatsRow({required this.nodes, required this.cache});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatChip(label: 'Nodes', value: _fmt(nodes)),
        const SizedBox(width: 12),
        _StatChip(label: 'Cache', value: _fmt(cache)),
      ],
    );
  }

  String _fmt(int n) {
    if (n > 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n > 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 11)),
          const SizedBox(width: 4),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 11)),
        ],
      ),
    );
  }
}
