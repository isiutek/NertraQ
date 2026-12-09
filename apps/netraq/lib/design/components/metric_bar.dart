import 'package:flutter/material.dart';

import '../tokens.dart';

/// Batang pemakaian sumber daya (CPU, RAM, disk) dengan label dan persentase.
class MetricBar extends StatelessWidget {
  const MetricBar({
    super.key,
    required this.label,
    required this.percent,
    this.warningAt = 85,
    this.criticalAt = 95,
  });

  final String label;
  final double percent;
  final double warningAt;
  final double criticalAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = NetraStatusColors.of(context);
    final value = percent.clamp(0, 100) / 100;
    final color = percent >= criticalAt
        ? status.critical
        : percent >= warningAt
            ? status.warning
            : theme.colorScheme.primary;

    return Semantics(
      label: '$label ${percent.round()} persen',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const Spacer(),
              Text(
                '${percent.round()}%',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontFeatures: metricFigures,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: NetraSpace.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(NetraRadius.pill),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 4,
              color: color,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}
