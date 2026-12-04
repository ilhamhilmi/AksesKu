# Status dan tindak lanjut

Dokumen ini mencatat tindak lanjut, bukan komitmen jadwal. Untuk fitur yang
sudah ada lihat [produk](about.md), [layar](screens.md), dan
[userflow](panduan-userflow.md).

## Prioritas verifikasi

1. Inventarisasi skema database tujuan dan pastikan RPC `my_liked_posts`,
   `my_comment_activity`, serta `delete_place_comment` tersedia, kompatibel,
   dan aman. Definisinya tidak ada di migrasi lokal.
2. Uji migrasi dan policy pada lingkungan pengembangan yang merepresentasikan
   skema dasar; koordinasikan setiap perubahan pada database bersama.
3. Uji autentikasi, upload/hapus foto, komentar, aktivitas, Realtime dan
   notifikasi dengan akun dan perangkat nyata, termasuk kegagalan jaringan.
4. Jalankan checklist [aksesibilitas](accessibility.md), termasuk screen reader,
   skala teks, kontras light/dark, reduce motion dan navigasi tanpa peta.
5. Audit kelengkapan terjemahan Indonesia/Inggris dan perilaku izin platform.

## Keterbatasan / pekerjaan lanjutan

- Laporan postingan belum disimpan atau diteruskan ke moderasi.
- Penghapusan foto storage setelah penghapusan postingan dapat gagal terpisah.
- Navigasi menggunakan rute umum dan tidak menjamin aksesibilitas perjalanan.
- Push notification dan dukungan offline penuh belum tersedia.
- Direktori platform bukan bukti bahwa semua platform telah diuji atau didukung.

Tambahkan fitur baru atau keputusan produk hanya setelah ruang lingkup dan
kontrak backend disepakati; jangan menandai checklist sebagai selesai tanpa
bukti pengujian.
