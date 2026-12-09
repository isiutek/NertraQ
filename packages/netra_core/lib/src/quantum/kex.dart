import 'openssh_version.dart';

/// Golongan algoritma pertukaran kunci SSH.
enum KexKind {
  /// Hybrid tahan-kuantum: ML-KEM atau sntrup761 digabung dengan X25519/ECDH.
  postQuantumHybrid,

  /// Klasik dan masih kuat hari ini, tetapi rentan "rekam sekarang, dekripsi nanti".
  classical,

  /// Lemah bahkan tanpa komputer kuantum (SHA-1, grup DH kecil).
  legacyWeak,

  /// Tidak dikenal.
  unknown,
}

/// Algoritma pertukaran kunci tahan-kuantum yang dikenali, urut dari yang paling diutamakan.
const postQuantumKex = [
  'mlkem768x25519-sha256',
  'sntrup761x25519-sha512',
  'sntrup761x25519-sha512@openssh.com',
  'mlkem768nistp256-sha256',
  'mlkem1024nistp384-sha384',
];

const _classicalKex = {
  'curve25519-sha256',
  'curve25519-sha256@libssh.org',
  'ecdh-sha2-nistp256',
  'ecdh-sha2-nistp384',
  'ecdh-sha2-nistp521',
  'diffie-hellman-group-exchange-sha256',
  'diffie-hellman-group14-sha256',
  'diffie-hellman-group16-sha512',
  'diffie-hellman-group18-sha512',
};

const _weakKex = {
  'diffie-hellman-group1-sha1',
  'diffie-hellman-group14-sha1',
  'diffie-hellman-group-exchange-sha1',
};

KexKind classifyKex(String name) {
  final n = name.trim();
  if (postQuantumKex.contains(n)) return KexKind.postQuantumHybrid;
  if (_classicalKex.contains(n)) return KexKind.classical;
  if (_weakKex.contains(n)) return KexKind.legacyWeak;
  return KexKind.unknown;
}

bool isPostQuantumKex(String name) =>
    classifyKex(name) == KexKind.postQuantumHybrid;

/// Urutan algoritma yang ditawarkan NetraQ sebagai klien SSH.
///
/// Algoritma lemah sengaja tidak ditawarkan sama sekali.
const defaultClientKex = [
  'mlkem768x25519-sha256',
  'sntrup761x25519-sha512',
  'sntrup761x25519-sha512@openssh.com',
  'curve25519-sha256',
  'curve25519-sha256@libssh.org',
  'ecdh-sha2-nistp256',
  'ecdh-sha2-nistp384',
  'diffie-hellman-group16-sha512',
  'diffie-hellman-group14-sha256',
];

/// Mode ketat: hanya algoritma tahan-kuantum. Koneksi gagal bila server tidak mendukung.
const strictClientKex = [
  'mlkem768x25519-sha256',
  'sntrup761x25519-sha512',
  'sntrup761x25519-sha512@openssh.com',
];

/// Algoritma yang akan disepakati menurut RFC 4253 §7.1: algoritma pertama
/// di daftar klien yang juga didukung server.
String? negotiateKex(List<String> client, List<String> server) {
  final supported = server.map((s) => s.trim()).toSet();
  for (final algorithm in client) {
    if (supported.contains(algorithm)) return algorithm;
  }
  return null;
}

/// Daftar `KexAlgorithms` yang direkomendasikan untuk `sshd_config`
/// berdasarkan versi OpenSSH server.
List<String> recommendedServerKex(OpenSshVersion version) {
  return [
    if (version.supportsMlkem) ...[
      'mlkem768x25519-sha256',
      'sntrup761x25519-sha512',
    ],
    if (version.supportsSntrup) 'sntrup761x25519-sha512@openssh.com',
    'curve25519-sha256',
    'curve25519-sha256@libssh.org',
  ];
}

/// Baris konfigurasi siap tempel untuk `/etc/ssh/sshd_config`.
String sshdKexConfigLine(OpenSshVersion version) =>
    'KexAlgorithms ${recommendedServerKex(version).join(',')}';

/// Membaca daftar `kexalgorithms` dari keluaran `sshd -T`.
List<String> parseSshdKexAlgorithms(String sshdTOutput) {
  for (final line in sshdTOutput.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.toLowerCase().startsWith('kexalgorithms ')) {
      return trimmed
          .substring('kexalgorithms '.length)
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
  }
  return const [];
}

/// Membaca daftar dari keluaran `ssh -Q kex` (satu algoritma per baris).
List<String> parseKexList(String output) => output
    .split('\n')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();
