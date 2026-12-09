import 'kex.dart';
import 'openssh_version.dart';

/// Kunci host server (dari `ssh-keygen -lf` atau handshake).
class HostKeyInfo {
  const HostKeyInfo(this.type, [this.bits]);

  /// Misalnya `RSA`, `ED25519`, `ECDSA`, `DSA`.
  final String type;
  final int? bits;

  bool get isWeak {
    final t = type.toUpperCase();
    if (t == 'DSA') return true;
    if (t == 'RSA') return (bits ?? 0) < 3072;
    return false;
  }

  /// Membaca satu baris keluaran `ssh-keygen -lf`, misalnya
  /// `256 SHA256:abc... root@web (ED25519)`.
  static HostKeyInfo? tryParse(String line) {
    final m = RegExp(r'^(\d+)\s+\S+\s+.*\((\w+)\)\s*$').firstMatch(line.trim());
    if (m == null) return null;
    return HostKeyInfo(m.group(2)!, int.parse(m.group(1)!));
  }
}

/// Data mentah yang dikumpulkan dari satu server untuk menilai kesiapan kuantum.
class QProbe {
  const QProbe({
    this.serverVersion,
    this.serverKex = const [],
    this.hostKeys = const [],
    this.domainTlsPostQuantum = const {},
  });

  final OpenSshVersion? serverVersion;

  /// Algoritma pertukaran kunci yang ditawarkan server.
  final List<String> serverKex;
  final List<HostKeyInfo> hostKeys;

  /// Domain yang dilayani server → apakah HTTPS-nya menawarkan grup hybrid
  /// seperti `X25519MLKEM768`.
  final Map<String, bool> domainTlsPostQuantum;
}

enum QSeverity { info, warning, critical }

class QFinding {
  const QFinding({
    required this.severity,
    required this.title,
    required this.recommendation,
    this.pointsLost = 0,
  });

  final QSeverity severity;
  final String title;
  final String recommendation;
  final int pointsLost;
}

enum QGrade {
  good('Siap kuantum'),
  fair('Sebagian siap'),
  poor('Belum siap');

  const QGrade(this.label);
  final String label;
}

/// Hasil penilaian kesiapan kuantum satu server (Q-Score 0–100).
class QScore {
  const QScore({
    required this.score,
    required this.negotiatedKex,
    required this.findings,
  });

  final int score;

  /// Algoritma yang akan disepakati antara NetraQ dan server.
  final String? negotiatedKex;
  final List<QFinding> findings;

  /// Lencana Q: hijau bila koneksi saat ini tahan-kuantum.
  bool get connectionPostQuantum =>
      negotiatedKex != null && isPostQuantumKex(negotiatedKex!);

  QGrade get grade {
    if (!connectionPostQuantum) return QGrade.poor;
    if (score >= 80) return QGrade.good;
    return QGrade.fair;
  }
}

/// Bobot maksimum tiap komponen Q-Score. Jumlahnya 100.
abstract final class QWeights {
  static const keyExchange = 50;
  static const openSshVersion = 15;
  static const hostKeys = 15;
  static const noWeakKex = 10;
  static const tls = 10;
}

/// Menilai kesiapan kuantum satu server.
QScore evaluateQReadiness(
  QProbe probe, {
  List<String> clientKex = defaultClientKex,
}) {
  final findings = <QFinding>[];
  var score = 0;
  final version = probe.serverVersion;

  // 1. Pertukaran kunci yang benar-benar disepakati.
  final negotiated = negotiateKex(clientKex, probe.serverKex);
  if (negotiated == null) {
    findings.add(const QFinding(
      severity: QSeverity.critical,
      title: 'Tidak ada algoritma pertukaran kunci yang cocok',
      recommendation: 'Periksa KexAlgorithms di sshd_config server.',
      pointsLost: QWeights.keyExchange,
    ));
  } else if (negotiated.startsWith('mlkem')) {
    score += QWeights.keyExchange;
  } else if (isPostQuantumKex(negotiated)) {
    score += QWeights.keyExchange - 10;
    findings.add(const QFinding(
      severity: QSeverity.info,
      title: 'Koneksi tahan-kuantum memakai sntrup761',
      recommendation:
          'Perbarui OpenSSH ke 9.9 atau lebih baru agar memakai ML-KEM, '
          'algoritma standar NIST (FIPS 203).',
      pointsLost: 10,
    ));
  } else {
    findings.add(QFinding(
      severity: QSeverity.critical,
      title: 'Koneksi belum tahan-kuantum ($negotiated)',
      recommendation: version != null && version.supportsSntrup
          ? 'Server mendukung algoritma tahan-kuantum tetapi tidak menawarkannya. '
              'Terapkan: ${sshdKexConfigLine(version)}'
          : 'Perbarui OpenSSH ke 9.9 atau lebih baru, lalu aktifkan mlkem768x25519-sha256.',
      pointsLost: QWeights.keyExchange,
    ));
  }

  // 2. Versi OpenSSH.
  if (version == null) {
    findings.add(const QFinding(
      severity: QSeverity.warning,
      title: 'Versi OpenSSH server tidak terdeteksi',
      recommendation:
          'Pastikan server memakai OpenSSH dan banner versinya terbaca.',
      pointsLost: QWeights.openSshVersion,
    ));
  } else if (version.mlkemIsDefault) {
    score += QWeights.openSshVersion;
  } else if (version >= const OpenSshVersion(9, 0)) {
    score += QWeights.openSshVersion - 5;
    findings.add(QFinding(
      severity: QSeverity.info,
      title: '$version belum menjadikan ML-KEM default',
      recommendation:
          'OpenSSH 10.0 ke atas memakai mlkem768x25519-sha256 secara default.',
      pointsLost: 5,
    ));
  } else {
    findings.add(QFinding(
      severity: QSeverity.warning,
      title: '$version sudah usang',
      recommendation: 'Perbarui sistem operasi atau paket openssh-server.',
      pointsLost: QWeights.openSshVersion,
    ));
  }

  // 3. Algoritma lemah yang masih ditawarkan.
  final weak = probe.serverKex
      .where((k) => classifyKex(k) == KexKind.legacyWeak)
      .toList();
  if (weak.isEmpty) {
    score += QWeights.noWeakKex;
  } else {
    findings.add(QFinding(
      severity: QSeverity.warning,
      title: 'Server masih menawarkan algoritma lemah: ${weak.join(', ')}',
      recommendation: 'Hapus algoritma berbasis SHA-1 dari KexAlgorithms.',
      pointsLost: QWeights.noWeakKex,
    ));
  }

  // 4. Kunci host.
  final weakKeys = probe.hostKeys.where((k) => k.isWeak).toList();
  if (weakKeys.isEmpty) {
    score += QWeights.hostKeys;
  } else {
    findings.add(QFinding(
      severity: QSeverity.warning,
      title: 'Kunci host lemah: '
          '${weakKeys.map((k) => '${k.type}${k.bits != null ? '-${k.bits}' : ''}').join(', ')}',
      recommendation:
          'Gunakan kunci host Ed25519 dan hapus kunci RSA di bawah 3072 bit atau DSA.',
      pointsLost: QWeights.hostKeys,
    ));
  }
  if (probe.hostKeys.isNotEmpty) {
    findings.add(const QFinding(
      severity: QSeverity.info,
      title: 'Tanda tangan kunci host masih algoritma klasik',
      recommendation:
          'Belum ada standar tanda tangan pasca-kuantum yang didukung OpenSSH. '
          'NetraQ akan menawarkan migrasi ke ML-DSA begitu tersedia.',
    ));
  }

  // 5. HTTPS di domain yang dilayani server.
  final domains = probe.domainTlsPostQuantum;
  if (domains.isEmpty) {
    score += QWeights.tls;
  } else {
    final notReady =
        domains.entries.where((e) => !e.value).map((e) => e.key).toList();
    final ready = domains.length - notReady.length;
    final earned = (QWeights.tls * ready / domains.length).round();
    score += earned;
    if (notReady.isNotEmpty) {
      findings.add(QFinding(
        severity: QSeverity.warning,
        title: 'HTTPS belum tahan-kuantum: ${notReady.join(', ')}',
        recommendation: 'Perbarui OpenSSL web server ke 3.5 atau lebih baru; '
            'grup X25519MLKEM768 akan aktif secara default.',
        pointsLost: QWeights.tls - earned,
      ));
    }
  }

  findings.sort((a, b) => b.severity.index.compareTo(a.severity.index));
  return QScore(
    score: score,
    negotiatedKex: negotiated,
    findings: List.unmodifiable(findings),
  );
}
