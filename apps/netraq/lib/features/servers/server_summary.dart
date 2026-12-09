import 'package:netra_core/netra_core.dart';

/// Kondisi umum server, ditampilkan sebagai titik status.
enum ServerHealth {
  healthy('Sehat'),
  warning('Peringatan'),
  critical('Kritis'),
  offline('Tidak terhubung');

  const ServerHealth(this.label);
  final String label;
}

/// Ringkasan satu server untuk kartu di daftar server.
class ServerSummary {
  const ServerSummary({
    required this.id,
    required this.name,
    required this.host,
    required this.tag,
    required this.cpuPercent,
    required this.memoryPercent,
    required this.diskPercent,
    required this.qScore,
    this.online = true,
    this.alerts = const [],
  });

  final String id;
  final String name;
  final String host;
  final String tag;
  final double cpuPercent;
  final double memoryPercent;
  final double diskPercent;
  final QScore qScore;
  final bool online;
  final List<String> alerts;

  /// Ambang yang sama dengan pengaturan alert default.
  ServerHealth get health {
    if (!online) return ServerHealth.offline;
    final worst = [cpuPercent, memoryPercent, diskPercent]
        .reduce((a, b) => a > b ? a : b);
    if (worst >= 95) return ServerHealth.critical;
    if (worst >= 85 || alerts.isNotEmpty) return ServerHealth.warning;
    return ServerHealth.healthy;
  }
}

/// Data contoh untuk mode demo. Q-Score dihitung oleh `netra_core`
/// dari data server yang realistis, bukan angka karangan.
List<ServerSummary> demoServers() => [
      ServerSummary(
        id: 'web-prod',
        name: 'web-prod',
        host: '203.0.113.10',
        tag: 'Produksi',
        cpuPercent: 23,
        memoryPercent: 61,
        diskPercent: 48,
        qScore: evaluateQReadiness(const QProbe(
          serverVersion: OpenSshVersion(10, 0, 1),
          serverKex: [
            'mlkem768x25519-sha256',
            'sntrup761x25519-sha512',
            'curve25519-sha256'
          ],
          hostKeys: [HostKeyInfo('ED25519', 256)],
          domainTlsPostQuantum: {'toko.contoh.id': true},
        )),
      ),
      ServerSummary(
        id: 'db-prod',
        name: 'db-prod',
        host: '203.0.113.11',
        tag: 'Produksi',
        cpuPercent: 41,
        memoryPercent: 88,
        diskPercent: 72,
        alerts: const ['Memori di atas 85% selama 10 menit'],
        qScore: evaluateQReadiness(const QProbe(
          serverVersion: OpenSshVersion(8, 9, 1),
          serverKex: [
            'sntrup761x25519-sha512@openssh.com',
            'curve25519-sha256'
          ],
          hostKeys: [HostKeyInfo('ED25519', 256), HostKeyInfo('RSA', 3072)],
        )),
      ),
      ServerSummary(
        id: 'lab-lama',
        name: 'lab-lama',
        host: '198.51.100.7',
        tag: 'Uji coba',
        cpuPercent: 4,
        memoryPercent: 22,
        diskPercent: 96,
        qScore: evaluateQReadiness(const QProbe(
          serverVersion: OpenSshVersion(7, 4),
          serverKex: ['curve25519-sha256', 'diffie-hellman-group14-sha1'],
          hostKeys: [HostKeyInfo('RSA', 2048)],
        )),
      ),
    ];
