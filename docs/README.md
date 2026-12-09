# Dokumentasi NetraQ

- **Rancangan produk dan teknis**: dokumen "Rancangan Aplikasi Manajemen VPS Mobile" (Claude Docs),
  mencakup ringkasan, lingkup fitur, model bisnis open-core, arsitektur, sistem keamanan,
  kriptografi tahan-kuantum, desain tampilan, kualitas, dan roadmap.
- [Kebijakan keamanan](../SECURITY.md)
- [Panduan kontribusi](../CONTRIBUTING.md)

## Keputusan arsitektur (ringkas)

| Keputusan | Alasan |
| --- | --- |
| Flutter, Android lebih dulu | Satu kode; iOS dipertimbangkan setelah v2.0 |
| Domain di `packages/netra_core` (Dart murni) | Aturan keamanan bisa diuji tanpa perangkat; layar tidak bisa melewatinya |
| Tanpa backend, tanpa akun | Data hanya di perangkat dan server milik pengguna |
| Pertukaran kunci hybrid tahan-kuantum diutamakan | Melindungi dari serangan "rekam sekarang, dekripsi nanti" |
| Jenis kunci tidak ditanam mati (crypto-agility) | P-256/Ed25519 usang menurut NIST IR 8547 setelah 2030 |
