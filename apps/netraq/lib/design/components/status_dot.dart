import 'package:flutter/material.dart';

import '../../features/servers/server_summary.dart';
import '../tokens.dart';

Color healthColor(BuildContext context, ServerHealth health) {
  final s = NetraStatusColors.of(context);
  return switch (health) {
    ServerHealth.healthy => s.good,
    ServerHealth.warning => s.warning,
    ServerHealth.critical => s.critical,
    ServerHealth.offline => s.neutral,
  };
}

/// Titik status kecil. Warna tidak pernah menjadi satu-satunya penanda:
/// pembaca layar menerima label kondisinya.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.health, this.size = 10});

  final ServerHealth health;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = healthColor(context, health);
    return Semantics(
      label: 'Status: ${health.label}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: health == ServerHealth.offline ? Colors.transparent : color,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }
}
