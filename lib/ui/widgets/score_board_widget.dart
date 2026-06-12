import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ScoreBoardWidget extends StatelessWidget {
  final int nsTricks;
  final int ewTricks;
  final int targetTricks;
  final int totalTricks;

  const ScoreBoardWidget({
    super.key,
    required this.nsTricks,
    required this.ewTricks,
    required this.targetTricks,
    required this.totalTricks,
  });

  @override
  Widget build(BuildContext context) {
    final nsAchieved = nsTricks >= targetTricks;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: nsAchieved
              ? AppTheme.success.withOpacity(0.5)
              : Colors.white12,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _TeamScore(
            label: 'NS',
            tricks: nsTricks,
            target: targetTricks,
            total: totalTricks,
            color: AppTheme.north,
          ),
          Column(
            children: [
              const Text('vs',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                '${nsTricks + ewTricks}/$totalTricks',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11),
              ),
            ],
          ),
          _TeamScore(
            label: 'EW',
            tricks: ewTricks,
            target: 0,
            total: totalTricks,
            color: AppTheme.east,
          ),
        ],
      ),
    );
  }
}

class _TeamScore extends StatelessWidget {
  final String label;
  final int tricks;
  final int target;
  final int total;
  final Color color;

  const _TeamScore({
    required this.label,
    required this.tricks,
    required this.target,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final onTarget = tricks >= target && target > 0;
    return Column(
      children: [
        Text(label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          tricks.toString(),
          style: TextStyle(
            color: onTarget ? AppTheme.success : AppTheme.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (target > 0)
          Text(
            'target: $target',
            style: TextStyle(
              color: color.withOpacity(0.7),
              fontSize: 10,
            ),
          ),
      ],
    );
  }
}
