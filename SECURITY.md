# Kebijakan Keamanan

## Melaporkan kerentanan

Jangan membuka issue publik untuk kerentanan. Gunakan **GitHub Security Advisories**
(tab *Security* → *Report a vulnerability*) di repo ini. Sertakan langkah reproduksi, versi aplikasi,
dan dampaknya. Target respons awal: **72 jam**. Perbaikan dirilis sebelum detail dipublikasikan.

## Model ancaman (ringkas)

| Ancaman | Penangkal |
| --- | --- |
| Ponsel hilang/dicuri dalam keadaan terbuka | Kunci otomatis 30 detik di latar, biometrik, kunci SSH hanya bisa dipakai setelah autentikasi pengguna |
| Malware/root membaca penyimpanan | Kunci privat di StrongBox/TEE dan tidak bisa diekspor; database lokal terenkripsi |
| Man-in-the-middle | Host-key pinning, perbandingan visual sidik jari, penolakan keras bila kunci berubah |
| Salah ketuk aksi merusak | Klasifikasi risiko aman/sedang/tinggi/kritis; aksi kritis butuh biometrik + jeda |
| AI atau runbook menjalankan perintah berbahaya | Policy engine di `netra_core` memblokir pola berbahaya; persetujuan manual |
| Rekam sekarang, dekripsi nanti (komputer kuantum) | Pertukaran kunci hybrid ML-KEM/sntrup761 diutamakan; lencana Q per server |
| Rantai pasok | Dependensi dikunci dan dipindai; manifes katalog ditandatangani |

## Prinsip yang tidak boleh dilanggar

1. Kunci privat dan password tidak pernah ditulis ke log, berkas biasa, atau clipboard.
2. Password sudo tidak pernah disimpan permanen.
3. Setiap aksi tulis ke server melewati `CommandPolicy` dan tercatat di audit log.
4. Fitur keamanan tidak pernah dijadikan fitur berbayar.
