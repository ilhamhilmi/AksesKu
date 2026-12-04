# Layar dan navigasi AksesKu

Alur rinci termasuk cabang gagal dan batal: [panduan userflow](panduan-userflow.md).
Label antarmuka dapat berubah mengikuti bahasa Indonesia atau Inggris.

| Layar | Perilaku utama |
|---|---|
| Masuk / Daftar | Autentikasi email; pendaftaran dengan nama, username, kata sandi, dan persetujuan. Konfirmasi email bergantung konfigurasi Supabase. |
| Beranda | Feed dengan refresh dan pagination; detail, like, navigasi, profil pemosting, menu postingan dan lonceng notifikasi. |
| Cari | Cari tempat atau pengguna; kategori, fasilitas dan urutan pada hasil tempat. |
| Buat | Kamera/galeri, hingga tiga foto, nama, cerita, kategori, fasilitas opsional dan lokasi perangkat. |
| Peta | Pin tempat berkoordinat, popup kartu, lokasi saya, detail dan navigasi. |
| Detail | Foto, cerita, fasilitas, pemosting, like, komentar, laporan dan navigasi. Komentar tersimpan di server. |
| Navigasi | Rute, estimasi, jarak dan petunjuk; pilihan panduan suara dan arah peta. Rute tidak dijamin aksesibel. |
| Profil | Profil sendiri atau publik, statistik, badge dan postingan; profil sendiri dapat diedit. |
| Edit profil | Nama, username dan avatar; foto dapat dipilih atau diambil lalu di-crop. |
| Notifikasi | Like yang dikelompokkan per postingan dan pencapaian badge; dibaca saat kotak masuk dibuka. |
| Aktivitas | Tab postingan yang disukai dan komentar sendiri; komentar dapat dihapus. Bergantung pada RPC backend yang belum ada di migrasi lokal. |
| Menu profil | Notifikasi, panduan badge, aktivitas, izin aplikasi, bahasa, mode gelap, tentang dan keluar. |

Dock menggunakan lima tab: Beranda, Cari, Buat, Peta dan Profil. Jika data,
izin atau jaringan tidak tersedia, layar terkait menampilkan state gagal atau
kosong dan, bila tersedia, aksi coba lagi. Laporan postingan saat ini hanya
konfirmasi lokal, bukan pengiriman laporan ke backend.
