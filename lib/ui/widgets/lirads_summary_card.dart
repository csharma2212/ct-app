import 'package:ct_app/domain/lirads_models.dart';
import 'package:flutter/material.dart';

class LiradsSummaryCard extends StatelessWidget {
  const LiradsSummaryCard({
    super.key,
    required this.input,
    required this.result,
    this.lockExplanation,
  });

  final LiradsInput input;
  final LiradsResult result;
  final String? lockExplanation;

  Color _badgeColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (result.category) {
      LiradsCategory.lr1 || LiradsCategory.lr2 => Colors.teal.shade700,
      LiradsCategory.lr3 => Colors.amber.shade800,
      LiradsCategory.lr4 => Colors.deepOrange.shade700,
      LiradsCategory.lr5 || LiradsCategory.lrTiv => scheme.error,
      LiradsCategory.lrM => Colors.purple.shade700,
      _ => scheme.secondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = _badgeColor(context);

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    result.category.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  'Seg ${input.couinaudSegment} • ${input.sizeMm.toStringAsFixed(1)} mm',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Rule: ${result.appliedRule}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (lockExplanation != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  lockExplanation!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
