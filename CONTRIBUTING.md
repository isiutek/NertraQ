# Panduan Kontribusi

Terima kasih ingin membantu NetraQ.

## Sebelum mulai

- Buka issue untuk perubahan besar agar arahnya disepakati dulu.
- Kerjakan di cabang sendiri, lalu buka pull request ke `main`.
- **CLA**: NetraQ memakai model open-core. Agar kode inti bisa dilisensikan ganda, setiap kontributor
  diminta menyetujui Contributor License Agreement sebelum PR pertama digabung.

## Standar kode

- Logika keamanan dan parsing ditulis di `packages/netra_core` (Dart murni, tanpa Flutter) dan wajib
  disertai tes.
- Layar tidak boleh memanggil SSH secara langsung. Semua perintah melewati `CommandPolicy`.
- Jalankan sebelum membuka PR:

```bash
cd packages/netra_core && dart format . && dart analyze && dart test
cd apps/netraq && dart format . && flutter analyze && flutter test
```

- Jangan pernah meng-commit kredensial, keystore, atau berkas `.env`.

## Workflow otomatis

| Workflow | Kapan berjalan | Fungsi |
| --- | --- | --- |
| **CI** | Setiap pull request dan push ke `main` | Analisis + tes `netra_core` dan aplikasi, lalu build APK debug (unduh dari tab *Actions* → artefak `netraq-debug-apk`) |
| **Format otomatis** | Push ke cabang selain `main` | Menjalankan `dart format` dan meng-commit hasilnya bila ada perubahan |
| **Bootstrap Android** | Push ke cabang selain `main` bila folder `apps/netraq/android` belum ada | Membuat folder platform dengan `flutter create` |

Commit dari bot (`github-actions[bot]`) di pull request perlu disetujui pemilik repo sebelum CI
berjalan. Bila commit berikutnya dari kontributor sudah lulus CI, persetujuan itu tidak wajib.

## Pesan commit

Gunakan kalimat singkat dalam bahasa Indonesia atau Inggris yang menjelaskan *apa* dan *mengapa*.
