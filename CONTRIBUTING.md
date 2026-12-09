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

## Pesan commit

Gunakan kalimat singkat dalam bahasa Indonesia atau Inggris yang menjelaskan *apa* dan *mengapa*.
