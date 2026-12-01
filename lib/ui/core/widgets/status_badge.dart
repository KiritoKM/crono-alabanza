import 'package:flutter/material.dart';

import '../../../domain/models/workload_stats.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.compact = false,
  });

  factory StatusBadge.workload({
    Key? key,
    required BuildContext context,
    required WorkloadLevel level,
    String? customLabel,
    bool compact = false,
  }) {
    final wc = context.workloadColors;
    return StatusBadge(
      key: key,
      label: customLabel ?? level.label,
      foreground: wc.fgFor(level),
      background: wc.bgFor(level),
      compact: compact,
    );
  }

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: compact ? 12 : 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: foreground,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
