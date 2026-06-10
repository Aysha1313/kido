import 'package:flutter/material.dart';

import '../core/models/card.dart' as game;

class PlayingCardChip extends StatelessWidget {
  const PlayingCardChip({
    super.key,
    required this.card,
    required this.onTap,
    this.selected = false,
    this.compact = false,
  });

  final game.Card card;
  final VoidCallback onTap;
  final bool selected;
  final bool compact;

  Color _suitColor() {
    return switch (card.suit) {
      game.CardSuit.clubs => const Color(0xFF1F3A3D),
      game.CardSuit.diamonds => const Color(0xFFC47F2C),
      game.CardSuit.hearts => const Color(0xFFB91C1C),
      game.CardSuit.spades => const Color(0xFF111827),
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _suitColor();
    return Material(
      color: selected ? color.withValues(alpha: 0.18) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 8 : 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : color.withValues(alpha: 0.16),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                card.rank.label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 13 : 15,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                card.suit.symbol,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 12 : 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}