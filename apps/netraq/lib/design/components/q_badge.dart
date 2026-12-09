import 'package:flutter/material.dart';
import 'package:netra_core/netra_core.dart';

import '../tokens.dart';

/// Lencana Q: hijau bila koneksi tahan-kuantum, kuning bila jatuh ke algoritma klasik.
class QBadge extends StatelessWidget {
  const QBadge({super.key, required this.score, this.compact = false});

  final QScore score;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final status = NetraStatusColors.of(context);
    final pq = score.connectionPostQuantum;
    final color = pq ? status.good : status.warning;
    final label = pq
        ? 'Koneksi tahan-kuantum, Q-Score ${score.score}'
        : 'Koneksi belum tahan-kuantum, Q-Score ${score.score}';

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? NetraSpace.sm - 2 : NetraSpace.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(NetraRadius.pill),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Q',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 11 : 12,
                ),
              ),
              const SizedBox(width: NetraSpace.xs),
              Text(
                '${score.score}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 11 : 12,
                  fontFeatures: metricFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
