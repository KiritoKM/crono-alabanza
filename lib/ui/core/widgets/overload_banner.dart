import 'package:flutter/material.dart';

import '../../../domain/models/workload_stats.dart';
import '../../../domain/models/worship_server.dart';
import '../theme/app_theme.dart';

class OverloadBanner extends StatelessWidget {
  const OverloadBanner({
    super.key,
    required this.alert,
    this.onSwapAlternative,
  });

  final OverloadRecommendationAlert alert;
  final ValueChanged<WorshipServer>? onSwapAlternative;

  @override
  Widget build(BuildContext context) {
    final wc = context.workloadColors;
    final fg = alert.isStreakAlert ? wc.overloadedFg : wc.moderateFg;
    final bg = alert.isStreakAlert ? wc.overloadedBg : wc.moderateBg;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                alert.isStreakAlert
                    ? Icons.warning_amber_rounded
                    : Icons.lightbulb_outline_rounded,
                size: 18,
                color: fg,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      alert.roleLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert.message,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onSwapAlternative != null &&
              alert.suggestedAlternatives.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final alt in alert.suggestedAlternatives)
                  ActionChip(
                    avatar: Icon(Icons.swap_horiz_rounded, size: 16, color: fg),
                    label: Text(
                      'Cambiar por ${alt.name}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    side: BorderSide(color: fg.withValues(alpha: 0.35)),
                    onPressed: () => onSwapAlternative!(alt),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
