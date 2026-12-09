/// Versi OpenSSH yang terbaca dari banner SSH atau keluaran `ssh -V`/`sshd -V`.
class OpenSshVersion implements Comparable<OpenSshVersion> {
  const OpenSshVersion(this.major, this.minor, [this.patch = 0]);

  final int major;
  final int minor;
  final int patch;

  static final _pattern = RegExp(r'OpenSSH_(\d+)\.(\d+)(?:p(\d+))?');

  /// Membaca versi dari teks seperti `SSH-2.0-OpenSSH_9.6p1 Ubuntu-3ubuntu13`
  /// atau `OpenSSH_10.0p2, OpenSSL 3.5.0`. Mengembalikan `null` bila bukan OpenSSH.
  static OpenSshVersion? tryParse(String text) {
    final m = _pattern.firstMatch(text);
    if (m == null) return null;
    return OpenSshVersion(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      m.group(3) == null ? 0 : int.parse(m.group(3)!),
    );
  }

  /// `sntrup761x25519-sha512@openssh.com` tersedia sejak OpenSSH 8.5
  /// dan menjadi default sejak 9.0.
  bool get supportsSntrup => this >= const OpenSshVersion(8, 5);

  /// `mlkem768x25519-sha256` dan nama standar `sntrup761x25519-sha512`
  /// tersedia sejak OpenSSH 9.9.
  bool get supportsMlkem => this >= const OpenSshVersion(9, 9);

  /// OpenSSH 10.0 menjadikan `mlkem768x25519-sha256` sebagai default.
  bool get mlkemIsDefault => this >= const OpenSshVersion(10, 0);

  @override
  int compareTo(OpenSshVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >=(OpenSshVersion other) => compareTo(other) >= 0;
  bool operator <(OpenSshVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is OpenSshVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => 'OpenSSH $major.$minor${patch > 0 ? 'p$patch' : ''}';
}
