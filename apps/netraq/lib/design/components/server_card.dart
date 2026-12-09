import 'package:flutter/material.dart';

import '../../features/servers/server_summary.dart';
import '../tokens.dart';
import 'metric_bar.dart';
import 'q_badge.dart';
import 'status_dot.dart';

/// Kartu satu server di daftar server: status lebih dulu, angka sebagai pendukung.
class ServerCard extends StatelessWidget {
  const ServerCard({super.key, required this.server, this.onTap});

  final ServerSummary server;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final health = server.health;

    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NetraRadius.card),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(NetraSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusDot(health: health),
                  const SizedBox(width: NetraSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(server.name,
                            style: theme.textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis),
                        Text(
                          '${server.host} · ${health.label}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: NetraSpace.sm),
                  QBadge(score: server.qScore),
                ],
              ),
              const SizedBox(height: NetraSpace.lg),
              Row(
                children: [
                  Expanded(
                      child:
                          MetricBar(label: 'CPU', percent: server.cpuPercent)),
                  const SizedBox(width: NetraSpace.md),
                  Expanded(
                      child: MetricBar(
                          label: 'RAM', percent: server.memoryPercent)),
                  const SizedBox(width: NetraSpace.md),
                  Expanded(
                      child: MetricBar(
                          label: 'Disk', percent: server.diskPercent)),
                ],
              ),
              if (server.alerts.isNotEmpty) ...[
                const SizedBox(height: NetraSpace.md),
                for (final alert in server.alerts)
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 16,
                          color: NetraStatusColors.of(context).warning),
                      const SizedBox(width: NetraSpace.xs),
                      Expanded(
                          child: Text(alert, style: theme.textTheme.bodySmall)),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
