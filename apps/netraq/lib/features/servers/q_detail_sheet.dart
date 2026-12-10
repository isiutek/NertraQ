import 'package:flutter/material.dart';
import 'package:netra_core/netra_core.dart';

import '../../design/components/q_badge.dart';
import '../../design/tokens.dart';
import 'server_summary.dart';

/// Lembar detail kesiapan kuantum satu server.
Future<void> showQDetailSheet(BuildContext context, ServerSummary server) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (context, controller) =>
          _QDetail(server: server, controller: controller),
    ),
  );
}

class _QDetail extends StatelessWidget {
  const _QDetail({required this.server, required this.controller});

  final ServerSummary server;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = server.qScore;
    final status = NetraStatusColors.of(context);

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(
          NetraSpace.xl, 0, NetraSpace.xl, NetraSpace.xxl),
      children: [
        Row(
          children: [
            Expanded(
                child: Text('Kesiapan kuantum',
                    style: theme.textTheme.titleLarge)),
            QBadge(score: q),
          ],
        ),
        const SizedBox(height: NetraSpace.xs),
        Text(server.name,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: NetraSpace.xl),
        Text(
          '${q.score}',
          style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w700, fontFeatures: metricFigures),
        ),
        Text(q.grade.label, style: theme.textTheme.titleMedium),
        const SizedBox(height: NetraSpace.sm),
        Text(
          q.negotiatedKex == null
              ? 'Tidak ada algoritma pertukaran kunci yang cocok.'
              : 'Pertukaran kunci: ${q.negotiatedKex}',
          style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
        ),
        const SizedBox(height: NetraSpace.xl),
        for (final f in q.findings) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                switch (f.severity) {
                  QSeverity.critical => Icons.error_outline,
                  QSeverity.warning => Icons.warning_amber_rounded,
                  QSeverity.info => Icons.info_outline,
                },
                size: 20,
                color: switch (f.severity) {
                  QSeverity.critical => status.critical,
                  QSeverity.warning => status.warning,
                  QSeverity.info => theme.colorScheme.onSurfaceVariant,
                },
              ),
              const SizedBox(width: NetraSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.title,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(f.recommendation, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (f.pointsLost > 0)
                Text(
                  '−${f.pointsLost}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: metricFigures,
                  ),
                ),
            ],
          ),
          const SizedBox(height: NetraSpace.lg),
        ],
        Text(
          'Algoritma kunci publik klasik dinyatakan usang oleh NIST setelah 2030 '
          '(${timeUntilDeprecation(DateTime.now()).inDays} hari lagi).',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
