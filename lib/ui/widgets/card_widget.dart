import 'package:flutter/material.dart';
import '../../models/card.dart';
import '../theme/app_theme.dart';

class CardWidget extends StatelessWidget {
  final CardModel card;
  final bool isSelected;
  final bool isHighlighted;
  final bool faceDown;
  final VoidCallback? onTap;
  final double width;
  final double height;

  const CardWidget({
    super.key,
    required this.card,
    this.isSelected = false,
    this.isHighlighted = false,
    this.faceDown = false,
    this.onTap,
    this.width = 56,
    this.height = 80,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: faceDown
              ? AppTheme.primary
              : (isSelected
                  ? AppTheme.accent.withOpacity(0.15)
                  : Colors.white),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppTheme.accent
                : isHighlighted
                    ? AppTheme.success
                    : Colors.grey.shade300,
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppTheme.accent.withOpacity(0.4)
                  : Colors.black.withOpacity(0.3),
              blurRadius: isSelected ? 8 : 4,
              offset: const Offset(1, 2),
            ),
          ],
        ),
        child: faceDown ? _buildBack() : _buildFront(),
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryLight],
        ),
      ),
      child: const Center(
        child: Icon(Icons.style, color: Colors.white38, size: 24),
      ),
    );
  }

  Widget _buildFront() {
    final color = AppTheme.suitColor(card.suit);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Stack(
        children: [
          // Top-left rank + suit
          Positioned(
            top: 2,
            left: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.rankLabel,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold, height: 1),
                ),
                Text(
                  card.suitSymbol,
                  style: TextStyle(color: color, fontSize: 10, height: 1),
                ),
              ],
            ),
          ),
          // Center suit symbol
          Center(
            child: Text(
              card.suitSymbol,
              style: TextStyle(color: color, fontSize: 18),
            ),
          ),
          // Bottom-right
          Positioned(
            bottom: 2,
            right: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  card.suitSymbol,
                  style: TextStyle(color: color, fontSize: 10, height: 1),
                ),
                Text(
                  card.rankLabel,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold, height: 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact inline card badge used in lists
class CardBadge extends StatelessWidget {
  final CardModel card;
  final bool small;

  const CardBadge({super.key, required this.card, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.suitColor(card.suit);
    final fontSize = small ? 11.0 : 13.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 2,
            offset: const Offset(0, 1),
          )
        ],
      ),
      child: Text(
        card.shortLabel,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
