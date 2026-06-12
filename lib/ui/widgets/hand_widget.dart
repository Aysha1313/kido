import 'package:flutter/material.dart';
import '../../models/card.dart';
import '../theme/app_theme.dart';
import 'card_widget.dart';

class HandWidget extends StatelessWidget {
  final String player;
  final List<CardModel> cards;
  final CardModel? selectedCard;
  final CardModel? highlightedCard;
  final ValueChanged<CardModel>? onCardTap;
  final bool compact;

  const HandWidget({
    super.key,
    required this.player,
    required this.cards,
    this.selectedCard,
    this.highlightedCard,
    this.onCardTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.playerColor(player);
    final name = AppTheme.playerName(player);
    final cw = compact ? 44.0 : 54.0;
    final ch = compact ? 62.0 : 76.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Player label
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Text(
            name,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: compact ? 11 : 13,
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Cards
        cards.isEmpty
            ? SizedBox(
                width: cw,
                height: ch,
                child: Center(
                  child: Icon(Icons.block,
                      color: Colors.grey.shade600, size: 20),
                ),
              )
            : Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: cards.map((c) {
                  return CardWidget(
                    card: c,
                    width: cw,
                    height: ch,
                    isSelected: c == selectedCard,
                    isHighlighted: c == highlightedCard,
                    onTap: onCardTap != null ? () => onCardTap!(c) : null,
                  );
                }).toList(),
              ),
      ],
    );
  }
}
