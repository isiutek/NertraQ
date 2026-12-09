import 'package:netra_core/netra_core.dart';
import 'package:test/test.dart';

void main() {
  test('algoritma rentan vs tahan kuantum', () {
    for (final a in [
      'ssh-ed25519',
      'ecdsa-sha2-nistp256',
      'rsa-sha2-512',
      'curve25519-sha256',
      'X25519'
    ]) {
      expect(isQuantumVulnerable(a), isTrue, reason: a);
    }
    for (final a in [
      'mlkem768x25519-sha256',
      'sntrup761x25519-sha512@openssh.com',
      'X25519MLKEM768',
      'ssh-mldsa-65',
      'aes256-gcm@openssh.com',
    ]) {
      expect(isQuantumVulnerable(a), isFalse, reason: a);
    }
  });

  test('status menurut jadwal NIST IR 8547', () {
    expect(transitionStatus('ssh-ed25519', DateTime.utc(2030, 12, 31)),
        TransitionStatus.acceptable);
    expect(transitionStatus('ssh-ed25519', DateTime.utc(2031, 1, 1)),
        TransitionStatus.deprecated);
    expect(transitionStatus('ssh-ed25519', DateTime.utc(2036, 1, 1)),
        TransitionStatus.disallowed);
    expect(transitionStatus('mlkem768x25519-sha256', DateTime.utc(2040)),
        TransitionStatus.acceptable);
  });

  test('hitung mundur ke tenggat', () {
    expect(timeUntilDeprecation(DateTime.utc(2030, 12, 31)),
        const Duration(days: 1));
    expect(timeUntilDeprecation(DateTime.utc(2032)), Duration.zero);
  });
}
