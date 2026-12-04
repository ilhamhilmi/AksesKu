# AksesKu — Produk

AksesKu membantu pengguna menemukan dan membagikan informasi aksesibilitas
tempat. Informasi berasal dari kontribusi pengguna dan bukan sertifikasi bahwa
suatu tempat atau perjalanan sepenuhnya aksesibel.

## Fitur saat ini

- Akun email/kata sandi, pendaftaran, profil sendiri dan profil publik.
- Beranda postingan dengan foto, fasilitas, like, detail, dan navigasi.
- Pencarian tempat berdasarkan teks, kategori dan fasilitas, serta pencarian
  pengguna berdasarkan nama atau username.
- Peta tempat, popup kartu, dan lokasi perangkat bila izin tersedia.
- Navigasi jalan kaki dengan rute, petunjuk dan panduan suara. Aplikasi
  memperingatkan bahwa aksesibilitas seluruh rute tidak dijamin.
- Membuat dan menghapus postingan sendiri; komentar tersimpan dan dapat dihapus
  oleh pemiliknya, bergantung pada backend yang menyediakan RPC penghapusan.
- Aktivitas postingan yang disukai dan komentar sendiri; membutuhkan RPC
  backend yang disebutkan di [model data](data-model.md).
- Notifikasi dalam aplikasi untuk like dan pencapaian badge; badge dihitung dari
  total like postingan pengguna yang masih tayang.
- Pengaturan mode gelap dan bahasa Indonesia/Inggris, disimpan di perangkat.

Lihat [layar](screens.md) dan [userflow](panduan-userflow.md) untuk rincian.

## Batasan

- Formulir laporan hanya menampilkan konfirmasi; laporan belum dikirim ke server.
- Notifikasi yang tersedia adalah kotak masuk in-app, bukan push notification.
- Fasilitas yang tidak tercatat berarti belum diketahui, bukan pasti tidak ada.
- Akses internet, izin perangkat, layanan peta/rute, dan konfigurasi backend
  memengaruhi ketersediaan fitur. Mode offline penuh belum dijanjikan.
- Beberapa fitur bergantung pada objek database yang tidak didefinisikan oleh
  migrasi yang ada di repo; lihat [model data](data-model.md).

## Kategori dan fasilitas

Kategori: Wisata, Kuliner, Transportasi, Ibadah, Fasilitas Umum, Fasilitas
Kesehatan, Pusat Perbelanjaan, dan Lainnya. Fasilitas yang dapat dipilih:
ramp, lift, toilet aksesibel, guiding block, dan parkir aksesibel. Definisi
kode berada di `lib/models/place_category.dart` dan `lib/models/facility.dart`.
