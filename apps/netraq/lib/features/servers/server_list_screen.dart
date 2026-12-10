import 'package:flutter/material.dart';

import '../../design/components/server_card.dart';
import '../../design/tokens.dart';
import 'onboarding_sheet.dart';
import 'q_detail_sheet.dart';
import 'server_summary.dart';

/// Layar utama: menjawab satu pertanyaan — "apakah server saya sehat?"
class ServerListScreen extends StatelessWidget {
  const ServerListScreen({super.key, required this.servers});

  final List<ServerSummary> servers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problems =
        servers.where((s) => s.health != ServerHealth.healthy).length;
    final notQuantum =
        servers.where((s) => !s.qScore.connectionPostQuantum).length;

    final groups = <String, List<ServerSummary>>{};
    for (final s in servers) {
      groups.putIfAbsent(s.tag, () => []).add(s);
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Server'),
            actions: [
              IconButton(
                tooltip: 'Cari',
                onPressed: () {},
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  NetraSpace.lg, 0, NetraSpace.lg, NetraSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    problems == 0
                        ? 'Semua ${servers.length} server sehat'
                        : '$problems dari ${servers.length} server perlu perhatian',
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (notQuantum > 0)
                    Text(
                      '$notQuantum server belum memakai koneksi tahan-kuantum',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  const SizedBox(height: NetraSpace.sm),
                  const _DemoBanner(),
                ],
              ),
            ),
          ),
          for (final entry in groups.entries) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    NetraSpace.lg, NetraSpace.sm, NetraSpace.lg, NetraSpace.sm),
                child: Text(
                  entry.key.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: NetraSpace.lg),
              sliver: SliverList.separated(
                itemCount: entry.value.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: NetraSpace.md),
                itemBuilder: (context, i) {
                  final server = entry.value[i];
                  return ServerCard(
                    server: server,
                    onTap: () => showQDetailSheet(context, server),
                  );
                },
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showOnboardingSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah server'),
      ),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: NetraSpace.md, vertical: NetraSpace.sm),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(NetraRadius.control),
      ),
      child: Row(
        children: [
          Icon(Icons.science_outlined, size: 16, color: scheme.primary),
          const SizedBox(width: NetraSpace.sm),
          Expanded(
            child: Text(
              'Mode demo: data contoh. Koneksi SSH hadir di fase MVP.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
