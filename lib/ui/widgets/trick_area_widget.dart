import 'package:flutter/material.dart';
import '../../models/card.dart';
import '../../models/trick.dart';
import '../theme/app_theme.dart';
import 'card_widget.dart';

class TrickAreaWidget extends StatelessWidget {
  final Trick trick;
  final String? winnerPlayer;

  const TrickAreaWidget({
    super.key,
    required this.trick,
    this.winnerPlayer,
  });

  @override
  Widget build(BuildContext context) {
    // Build map: player → card played
    final Map<String, CardModel?> played = {
      'N': null,
      'E': null,
      'S': null,
      'W': null,
    };
    for (final m in trick.plays) {
      played[m.player] = m.card;
    }

    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        color: AppTheme.surface.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lead suit indicator
          if (trick.leadSuit != null)
            Positioned(
              top: 6,
              child: _SuitLabel(trick.leadSuit!),
            ),
          // North
          Positioned(
            top: 8,
            child: _SlotCard(
              player: 'N',
              card: played['N'],
              isWinner: winnerPlayer == 'N',
            ),
          ),
          // West
          Positioned(
            left: 8,
            child: _SlotCard(
              player: 'W',
              card: played['W'],
              isWinner: winnerPlayer == 'W',
            ),
          ),
          // East
          Positioned(
            right: 8,
            child: _SlotCard(
              player: 'E',
              card: played['E'],
              isWinner: winnerPlayer == 'E',
            ),
          ),
          // South
          Positioned(
            bottom: 8,
            child: _SlotCard(
              player: 'S',
              card: played['S'],
              isWinner: winnerPlayer == 'S',
            ),
          ),
          // Center label
          Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.background.withOpacity(0.8),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
              child: const Center(
                child: Icon(Icons.style, color: Colors.white38, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final String player;
  final CardModel? card;
  final bool isWinner;

  const _SlotCard({
    required this.player,
    required this.card,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (card != null)
          CardWidget(
            card: card!,
            width: 46,
            height: 64,
            isHighlighted: isWinner,
          )
        else
          Container(
            width: 46,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white24, width: 1),
            ),
            child: Center(
              child: Text(
                player,
                style: TextStyle(
                  color: AppTheme.playerColor(player).withOpacity(0.5),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        if (isWinner)
          const Icon(Icons.star, color: AppTheme.accent, size: 14),
      ],
    );
  }
}

class _SuitLabel extends StatelessWidget {
  final String suit;
  const _SuitLabel(this.suit);

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.suitColor(suit);
    final symbols = {'S': '♠', 'H': '♥', 'D': '♦', 'C': '♣'};
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'Lead: ${symbols[suit]}',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
