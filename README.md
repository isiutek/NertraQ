# NetraQ

**Kelola VPS dari ponsel, dengan koneksi SSH tahan-kuantum.**

NetraQ (dibaca "Netra-Kyu") adalah aplikasi Android untuk memantau dan mengelola server lewat SSH.
*Netra* berarti mata; *Q* berasal dari *Quantum*: setiap koneksi mengutamakan pertukaran kunci
tahan-kuantum (ML-KEM hybrid), dan aplikasi membantu menyiapkan seluruh server menghadapi jadwal
migrasi kriptografi NIST IR 8547.

> Status: **Fase 0 — Fondasi** (belum siap dipakai). Lihat [roadmap](#roadmap).

## Prinsip

- **Aman sejak awal** — kunci SSH di hardware (Android Keystore/StrongBox), kunci aplikasi biometrik,
  aksi berisiko wajib konfirmasi, password sudo tidak pernah disimpan.
- **Tanpa backend dan tanpa akun** — perangkat berbicara langsung ke server Anda. Tidak ada telemetri default.
- **Tahan-kuantum** — `mlkem768x25519-sha256` → `sntrup761x25519-sha512` → algoritma klasik sebagai fallback,
  dengan lencana Q per server.
- **Fitur keamanan tidak pernah berbayar.**

## Struktur repo

```
apps/netraq/            Aplikasi Flutter (Android)
packages/netra_core/    Domain Dart murni: policy engine, risiko, parser metrik, Q-Score, jadwal NIST
docs/                   Rancangan dan catatan arsitektur
.github/workflows/      CI: analisis + tes
```

Lapisan Domain (`netra_core`) tidak bergantung pada Flutter, sehingga semua aturan keamanan bisa diuji
tanpa perangkat. Tampilan tidak pernah memanggil SSH langsung; setiap perintah melewati policy engine.

## Pengembangan

Prasyarat: Flutter stable (Dart ≥ 3.5) dan Android SDK.

```bash
# Domain
cd packages/netra_core
dart pub get
dart test

# Aplikasi
cd apps/netraq
flutter pub get
flutter test
flutter run
```

## Roadmap

| Fase | Isi | Gerbang |
| --- | --- | --- |
| 0 — Fondasi | Domain inti, sistem desain, CI, spike kunci hardware + ML-KEM | Kunci hardware dan ML-KEM lolos uji di perangkat |
| 1 — MVP (v1.0) | SSH tahan-kuantum + Q-Score, dashboard, terminal, file SFTP, layanan | Beta tertutup + audit MASVS L1 |
| 2 — v1.1–v1.2 | Audit keamanan server, Docker/Nginx/SSL, database, CBOM, backup age | Rilis Google Play + F-Droid |
| 3 — v2.0 | Runbook, asisten AI, berbagi akses, Rosenpass, lab ML-DSA | Audit MASVS L2 |

## Lisensi

Inti NetraQ berlisensi [GNU AGPL-3.0](LICENSE). Modul Pro bersifat tertutup dan tidak ada di repo ini.
Kontribusi memerlukan persetujuan CLA — lihat [CONTRIBUTING.md](CONTRIBUTING.md).
