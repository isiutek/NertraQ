import 'package:flutter/material.dart';

import '../../design/tokens.dart';

/// Pratinjau alur menambah server (3 langkah). Koneksi sungguhan hadir di fase MVP.
Future<void> showOnboardingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => const _OnboardingSteps(),
  );
}

class _OnboardingSteps extends StatelessWidget {
  const _OnboardingSteps();

  static const _steps = [
    (
      icon: Icons.dns_outlined,
      title: 'Tambah server',
      body:
          'Masukkan host, port, dan nama pengguna. Password hanya dipakai sekali.',
    ),
    (
      icon: Icons.fingerprint,
      title: 'Verifikasi kunci host',
      body:
          'Cocokkan sidik jari server untuk mencegah serangan man-in-the-middle.',
    ),
    (
      icon: Icons.key_outlined,
      title: 'Pasang kunci perangkat',
      body:
          'NetraQ membuat kunci di chip keamanan ponsel, lalu menawarkan menonaktifkan login password.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            NetraSpace.xl, 0, NetraSpace.xl, NetraSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tambah server', style: theme.textTheme.titleLarge),
            const SizedBox(height: NetraSpace.lg),
            for (var i = 0; i < _steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: NetraSpace.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor:
                          theme.colorScheme.primary.withValues(alpha: 0.14),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: NetraSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(_steps[i].icon, size: 18),
                              const SizedBox(width: NetraSpace.xs),
                              Text(_steps[i].title,
                                  style: theme.textTheme.titleSmall),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(_steps[i].body,
                              style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const FilledButton(
              onPressed: null,
              child: Text('Segera hadir di fase MVP'),
            ),
          ],
        ),
      ),
    );
  }
}
