/// Jadwal transisi kriptografi pasca-kuantum menurut NIST IR 8547
/// (final, 27 Oktober 2026).
///
/// Algoritma kunci publik yang rentan kuantum — termasuk RSA, ECDSA (P-256),
/// Ed25519, dan ECDH/X25519 klasik — usang (*deprecated*) setelah 2030 dan
/// dilarang (*disallowed*) setelah 2035.
library;

enum TransitionStatus {
  acceptable('Masih diterima'),
  deprecated('Usang'),
  disallowed('Dilarang');

  const TransitionStatus(this.label);
  final String label;
}

/// Hari pertama algoritma rentan kuantum berstatus usang.
final DateTime nistDeprecationStart = DateTime.utc(2031);

/// Hari pertama algoritma rentan kuantum berstatus dilarang.
final DateTime nistDisallowStart = DateTime.utc(2036);

/// Apakah sebuah algoritma SSH/TLS rentan terhadap komputer kuantum.
///
/// Algoritma hybrid (ML-KEM/sntrup761 + klasik) dan ML-DSA/SLH-DSA
/// dianggap tahan. Kriptografi simetris (AES, ChaCha20, SHA-2) tidak dinilai
/// di sini karena tetap aman dengan ukuran kunci yang memadai.
bool isQuantumVulnerable(String algorithm) {
  final a = algorithm.toLowerCase();
  if (a.contains('mlkem') ||
      a.contains('ml-kem') ||
      a.contains('sntrup') ||
      a.contains('mldsa') ||
      a.contains('ml-dsa') ||
      a.contains('slh-dsa') ||
      a.contains('slhdsa')) {
    return false;
  }
  const vulnerableMarkers = [
    'rsa',
    'dsa',
    'ecdsa',
    'ed25519',
    'ed448',
    'ecdh',
    'curve25519',
    'x25519',
    'x448',
    'diffie-hellman',
    'nistp256',
    'nistp384',
    'nistp521',
    'secp256r1',
    'secp384r1',
  ];
  return vulnerableMarkers.any(a.contains);
}

/// Status sebuah algoritma pada tanggal tertentu.
TransitionStatus transitionStatus(String algorithm, DateTime at) {
  if (!isQuantumVulnerable(algorithm)) return TransitionStatus.acceptable;
  final t = at.toUtc();
  if (!t.isBefore(nistDisallowStart)) return TransitionStatus.disallowed;
  if (!t.isBefore(nistDeprecationStart)) return TransitionStatus.deprecated;
  return TransitionStatus.acceptable;
}

/// Sisa waktu sebelum algoritma rentan kuantum menjadi usang.
/// Bernilai [Duration.zero] bila tenggatnya sudah lewat.
Duration timeUntilDeprecation(DateTime now) {
  final d = nistDeprecationStart.difference(now.toUtc());
  return d.isNegative ? Duration.zero : d;
}
