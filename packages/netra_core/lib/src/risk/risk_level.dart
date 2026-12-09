/// Tingkat risiko sebuah aksi terhadap server.
///
/// Urutan enum penting: semakin besar [index], semakin berisiko.
enum RiskLevel {
  /// Hanya membaca, tidak mengubah apa pun.
  safe('Aman'),

  /// Mengubah sesuatu yang bisa dipulihkan dengan mudah.
  medium('Sedang'),

  /// Bisa memutus layanan atau akses; perlu mengetik nama server.
  high('Tinggi'),

  /// Bisa merusak data atau sistem secara permanen; perlu biometrik + jeda.
  critical('Kritis');

  const RiskLevel(this.label);

  /// Label untuk ditampilkan ke pengguna.
  final String label;

  /// Apakah aksi ini perlu dikonfirmasi pengguna sebelum dijalankan.
  bool get needsConfirmation => index >= RiskLevel.medium.index;

  /// Mengembalikan tingkat yang lebih tinggi di antara dua tingkat.
  RiskLevel max(RiskLevel other) => other.index > index ? other : this;
}
