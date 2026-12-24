# Model data dan kontrak backend

Dokumen ini merangkum pemakaian di `lib/core/data/place_repository.dart` dan
migrasi lokal, bukan inventaris skema live. Database dasar dan beberapa objek
yang dipakai aplikasi tidak dibuat oleh migrasi dalam repositori ini.

## Data utama

| Objek | Penggunaan |
|---|---|
| `profiles` | Identitas profil, nama, username dan avatar; email bukan bagian direktori publik |
| `profile_directory` | View `id`, `username`, `name`, `avatar_url` untuk profil dan pencarian |
| `places`, `place_feed` | Postingan tempat dan view untuk feed, pencarian dan profil |
| `place_photos`, bucket `place-photos` | Foto tempat; foto pertama menjadi sampul |
| `place_likes` | Relasi suka pengguna-tempat |
| `place_comments` | Komentar: tempat, penulis, isi dan waktu; maksimal 500 karakter dan tidak boleh kosong |
| `mobile_notifications` | Kotak masuk like, badge, dan putusan moderasi, termasuk `read_at` |
| `place_reports` | Satu laporan per akun per postingan; hanya backend yang dapat menulis |
| bucket `profile-avatars` | Avatar publik PNG; unggah/hapus dibatasi ke folder pengguna |

Username valid 3–30 karakter: huruf kecil ASCII, angka, garis bawah, dan
titik hanya di antara kelompok karakter tersebut; unik tanpa membedakan kapital.
Migrasi username dapat mengganti username lama yang tidak valid menjadi
`user_…`. Nama, kategori, fasilitas, status dan mapping feed lainnya mengikuti
model Dart serta skema database tujuan.

## Operasi utama

| Operasi | Mekanisme |
|---|---|
| Feed dan profil | Baca `place_feed`, `profile_directory`; `search_profiles` untuk pencarian pengguna |
| Like | `toggle_place_like`, `my_place_likes`; `user_like_totals` untuk total badge |
| Buat postingan | Unggah 1–3 foto, lalu `place-moderation` memeriksa relevansi teks sebelum tayang |
| Laporkan postingan | Pada ≥5 pelapor unik, `place-moderation` memeriksa ulang teks; arsip dan notifikasi jika tidak relevan |
| Hapus postingan | `delete_place_post`, lalu klien mencoba menghapus foto di storage |
| Komentar | Baca dan insert `place_comments`; hapus melalui `delete_place_comment` |
| Aktivitas | `my_liked_posts` dan `my_comment_activity`, dengan limit dan offset |
| Notifikasi | Baca `mobile_notifications`, `mark_mobile_notifications_read`, dan subscription Realtime |
| Username | `username_available`; profil awal juga dibuat lewat trigger pendaftaran |

Pembuatan memvalidasi nama maksimal 120 karakter, deskripsi maksimal
4.000 karakter, koordinat, dan 1–3 foto di folder pemilik. Validasi UI bisa lebih ketat.
Jika Gemini tidak berhasil memutuskan, postingan baru tidak tayang dan harus
dikirim ulang. Laporan tetap tersimpan; pengiriman laporan berikutnya dapat
mencoba pemeriksaan ulang yang belum berhasil.
Penghapusan postingan dibatasi pemilik pada RPC; penghapusan file storage
sesudahnya bukan transaksi yang sama, sehingga file dapat tersisa jika gagal.
Badge perunggu/perak/emas dimulai pada 25/50/100 like. Trigger notifikasi
merangkum like per postingan dan mencatat pencapaian badge.

Saat ini detail memuat maksimal 100 komentar terbaru. Profil memuat maksimal
100 thumbnail postingan sehingga jumlah postingan yang ditampilkan juga
terbatas; total like profil dihitung terpisah melalui RPC. Pencarian pengguna
dibatasi 30 hasil oleh migrasi.

## Migrasi dan keamanan

Migrasi lokal berurutan dari `20261109000000_place_like_rpc.sql` hingga
`20261224000000_place_moderation.sql`. Migrasi tersebut mengandalkan
skema dasar yang sudah ada, termasuk tabel tempat, profil, like, view feed,
bucket foto dan enum terkait; migrasi ini bukan bootstrap database kosong.

**Kesenjangan yang perlu diverifikasi:** kode memanggil `my_liked_posts`,
`my_comment_activity`, dan `delete_place_comment`, tetapi definisi ketiganya
tidak ada di `supabase/migrations/`. Aktivitas dan hapus komentar memerlukan
fungsi yang kompatibel di database tujuan; keberadaan dan keamanan fungsi
tersebut belum diverifikasi. Jangan menganggap seluruh fitur siap hanya karena
migrasi lokal berhasil.

Migrasi komentar mengaktifkan RLS untuk membaca dan menambah komentar pada
tempat yang terbit dan tidak diarsipkan. Migrasi notifikasi membatasi baca
ke pemilik dan menggunakan trigger/RPC untuk perubahan. Fungsi `security
definer`, grants, policy pada skema dasar dan storage harus ditinjau di
database tujuan. RLS dan kunci publik bukan pengganti audit keamanan; jangan
menjalankan perubahan pada database bersama tanpa koordinasi.
