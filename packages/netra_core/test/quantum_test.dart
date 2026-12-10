import 'package:netra_core/netra_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenSshVersion', () {
    test('membaca banner dan ssh -V', () {
      expect(OpenSshVersion.tryParse('SSH-2.0-OpenSSH_9.6p1 Ubuntu-3ubuntu13'),
          const OpenSshVersion(9, 6, 1));
      expect(
          OpenSshVersion.tryParse('OpenSSH_10.0p2, OpenSSL 3.5.0 8 Apr 2025'),
          const OpenSshVersion(10, 0, 2));
      expect(OpenSshVersion.tryParse('SSH-2.0-dropbear_2022.83'), isNull);
    });

    test('kemampuan per versi', () {
      const v84 = OpenSshVersion(8, 4);
      const v92 = OpenSshVersion(9, 2);
      const v99 = OpenSshVersion(9, 9);
      const v100 = OpenSshVersion(10, 0);
      expect(v84.supportsSntrup, isFalse);
      expect(v92.supportsSntrup, isTrue);
      expect(v92.supportsMlkem, isFalse);
      expect(v99.supportsMlkem, isTrue);
      expect(v99.mlkemIsDefault, isFalse);
      expect(v100.mlkemIsDefault, isTrue);
      expect(v92 < v100, isTrue);
    });
  });

  group('kex', () {
    test('klasifikasi', () {
      expect(classifyKex('mlkem768x25519-sha256'), KexKind.postQuantumHybrid);
      expect(classifyKex('sntrup761x25519-sha512@openssh.com'),
          KexKind.postQuantumHybrid);
      expect(classifyKex('curve25519-sha256'), KexKind.classical);
      expect(classifyKex('diffie-hellman-group14-sha1'), KexKind.legacyWeak);
      expect(classifyKex('buatan-sendiri'), KexKind.unknown);
    });

    test('negosiasi mengikuti urutan klien', () {
      expect(
        negotiateKex(defaultClientKex,
            ['curve25519-sha256', 'sntrup761x25519-sha512@openssh.com']),
        'sntrup761x25519-sha512@openssh.com',
      );
      expect(negotiateKex(strictClientKex, ['curve25519-sha256']), isNull);
      expect(defaultClientKex.any((k) => classifyKex(k) == KexKind.legacyWeak),
          isFalse);
    });

    test('rekomendasi sshd_config sesuai versi', () {
      expect(
        sshdKexConfigLine(const OpenSshVersion(10, 0)),
        'KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,'
        'sntrup761x25519-sha512@openssh.com,curve25519-sha256,curve25519-sha256@libssh.org',
      );
      expect(recommendedServerKex(const OpenSshVersion(9, 0)).first,
          'sntrup761x25519-sha512@openssh.com');
      expect(recommendedServerKex(const OpenSshVersion(8, 2)).first,
          'curve25519-sha256');
    });

    test('membaca sshd -T dan ssh -Q kex', () {
      const sshdT =
          'port 22\nkexalgorithms sntrup761x25519-sha512@openssh.com,curve25519-sha256\n';
      expect(parseSshdKexAlgorithms(sshdT),
          ['sntrup761x25519-sha512@openssh.com', 'curve25519-sha256']);
      expect(parseKexList('mlkem768x25519-sha256\n\ncurve25519-sha256\n'),
          hasLength(2));
    });
  });

  group('Q-Score', () {
    test('server modern bernilai 100 dan lencana hijau', () {
      final q = evaluateQReadiness(const QProbe(
        serverVersion: OpenSshVersion(10, 0, 1),
        serverKex: ['mlkem768x25519-sha256', 'curve25519-sha256'],
        hostKeys: [HostKeyInfo('ED25519', 256)],
        domainTlsPostQuantum: {'contoh.id': true},
      ));
      expect(q.score, 100);
      expect(q.connectionPostQuantum, isTrue);
      expect(q.grade, QGrade.good);
      expect(q.findings.where((f) => f.pointsLost > 0), isEmpty);
    });

    test('Ubuntu 22.04 (OpenSSH 8.9) memakai sntrup761', () {
      final q = evaluateQReadiness(const QProbe(
        serverVersion: OpenSshVersion(8, 9, 1),
        serverKex: ['sntrup761x25519-sha512@openssh.com', 'curve25519-sha256'],
        hostKeys: [HostKeyInfo('ED25519', 256), HostKeyInfo('RSA', 3072)],
      ));
      // 40 (sntrup) + 0 (versi < 9.0) + 10 + 15 + 10 = 75
      expect(q.score, 75);
      expect(q.connectionPostQuantum, isTrue);
      expect(q.grade, QGrade.fair);
    });

    test('server lama tanpa algoritma tahan-kuantum', () {
      final q = evaluateQReadiness(const QProbe(
        serverVersion: OpenSshVersion(7, 4),
        serverKex: ['curve25519-sha256', 'diffie-hellman-group14-sha1'],
        hostKeys: [HostKeyInfo('RSA', 2048)],
        domainTlsPostQuantum: {'a.id': true, 'b.id': false},
      ));
      // 0 + 0 + 0 + 0 + 5 = 5
      expect(q.score, 5);
      expect(q.connectionPostQuantum, isFalse);
      expect(q.grade, QGrade.poor);
      expect(q.findings.first.severity, QSeverity.critical);
    });

    test('membaca baris ssh-keygen -lf', () {
      final k = HostKeyInfo.tryParse('3072 SHA256:abc/def root@web (RSA)')!;
      expect(k.type, 'RSA');
      expect(k.bits, 3072);
      expect(k.isWeak, isFalse);
      expect(const HostKeyInfo('RSA', 2048).isWeak, isTrue);
      expect(const HostKeyInfo('DSA', 1024).isWeak, isTrue);
    });
  });
}
