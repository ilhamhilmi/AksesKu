# Rangkul Mobile — Produk

> **Status:** draf produk MVP, 2 November 2026
> **Dokumen teknis:** [`architecture.md`](./architecture.md) · **Data:** [`data-model.md`](./data-model.md) · **Layar:** [`screens.md`](./screens.md)
> **Referensi web:** https:rangkuldisabilitas.vercel.app

Rangkul Mobile adalah aplikasi sosial berbasis komunitas untuk **berbagi dan
menemukan informasi aksesibilitas tempat umum**, lalu **menavigasi ke tempat
tersebut**. Fokus MVP hanya pada fitur **Jelajahi** dari web Rangkul.

---

## 1. Deskripsi

Kita akan membuat sebuah mobile app seperti sosial media, tetapi ditujukan untuk
membantu teman disabilitas — terutama disabilitas kategori gangguan pada gerak
fisik yang membutuhkan jalur khusus pada destinasi yang ingin dia tuju.

Pengguna dapat memposting informasi sebuah tempat: apakah aksesibel atau tidak,
fasilitas apa yang tersedia, dan di mana titik lokasinya. Pengguna lain dapat
melihat, mencari, dan menekan tombol navigasi untuk menuju lokasi tersebut.

---

## 2. Masalah yang Ingin Diselesaikan

**Informasi aksesibilitas tempat sulit ditemukan.**
Penyandang disabilitas sering tidak tahu apakah sebuah tempat punya ramp, lift,
toilet aksesibel, guiding block, atau parkir khusus. Informasi ini jarang lengkap
dan tidak mudah dicari di platform yang umum dipakai. Akibatnya, mereka baru tahu
kondisi sebenarnya setelah sampai di lokasi.

**Masalah turunan yang ikut diselesaikan:**

- Informasi aksesibilitas tersebar di komentar media sosial dan tidak terstruktur.
- Peta biasa hanya menunjukkan titik, bukan kondisi jalur dan fasilitas di titik itu.
- Pengguna baru sadar jalur masuknya tidak bisa dilalui setelah tiba di lokasi.

---

## 3. Pengguna

| Pengguna | Kebutuhan utama | Yang didapat |
|---|---|---|
| Penyandang disabilitas fisik (pengguna kursi roda, tongkat, walker) | Tahu fasilitas dan jalur sebelum berangkat | Keputusan berangkat lebih percaya diri |
| Keluarga & pendamping | Mencari destinasi yang bisa diakses bersama | Informasi fasilitas dan titik lokasi |
| Masyarakat umum / relawan | Berbagi pengalaman aksesibilitas | Kontribusi cepat lewat postingan |

**Kebutuhan utama (jobs to be done):**

1. "Saat aku mau ke tempat baru, aku ingin tahu apakah aku bisa masuk dan bergerak
   di dalamnya."
2. "Saat aku menemukan tempat yang aksesibel, aku ingin membagikannya tanpa
   menulis panjang."
3. "Saat aku melihat tempat yang cocok, aku ingin langsung diarahkan ke sana."

---

## 4. Ruang Lingkup

### 4.1 Termasuk MVP

| Area | Fitur |
|---|---|
| Beranda | Timeline postingan orang lain; header dengan wordmark "Rangkul" di tengah dan ikon lonceng Notifikasi di kanan; kartu dengan profil pemosting di atas foto, kategori, nama, cerita, badge fasilitas disabilitas, tanggal posting, like (ikon jempol), **Lihat Detail**, dan **Navigasi** |
| Cari | Search bar + satu grid kategori tempat & fasilitas (2 kolom); kartu Lainnya terakhir; ketuk kartu langsung membuka hasilnya |
| Detail | Carousel foto dengan tombol kiri/kanan, nama tempat, kategori, fasilitas, cerita, like, laporkan, dan kolom komentar; peta & tombol navigasi menyusul |
| Peta | Peta penuh berpusat di lokasi pengguna; pin semua postingan dari database; ketuk pin → popup card jenis yang sama dengan kartu timeline |
| Tambah | Form postingan bertahap dengan GPS dan foto |
| Navigasi | Rute dari lokasi perangkat, petunjuk arah teks, panduan suara opsional |
| Notifikasi | Ikon lonceng di Beranda membuka layar notifikasi in-app; isi notifikasi belum diputuskan |
| Auth | Masuk, daftar, sesi, keluar (dibutuhkan untuk Tambah, like, dan notifikasi) |

### 4.2 Tidak Termasuk MVP

- Direktori komunitas dan pendaftaran komunitas.
- Volunteer, pendaftaran peserta, dashboard penyelenggara.
- Dashboard admin, verifikasi, antrean moderasi.
- Ulasan/rating komunitas, komentar tersambung database, follow, chat.
- **Profil pengguna dan postingan saya** — ditunda.
- Filter fasilitas dan bottom sheet filter lanjutan — belum diputuskan.
- Notifikasi push/email.
- Mode gelap.
- PWA/offline penuh.

Fitur di atas boleh ditambahkan setelah MVP, tetapi harus lewat pembaruan
dokumen ini dan roadmap.

---

## 5. Gambaran Alur

1. Pengguna dapat memposting informasi sebuah tempat apakah aksesibel atau tidak.
2. Saat posting, pengguna diminta detail: nama tempat, kategori, cerita, rating,
   fasilitas, dan foto.
3. Pengguna diminta lokasi perangkat (GPS) untuk menentukan titik koordinat
   postingan.
4. Pengguna yang melihat postingan dapat menekan tombol navigasi untuk diarahkan
   ke lokasi yang dicantumkan pada postingan.
5. Pengguna lain dapat memberi like (ikon jempol) pada postingan.

### 5.1 Alur pertama kali membuka aplikasi

```text
Splash → Onboarding singkat → Minta izin lokasi (dengan penjelasan)
      → Beranda (timeline) → buka detail → navigasi
```

Jika izin lokasi ditolak, pengguna tetap bisa menjelajah. Izin diminta ulang
secara kontekstual saat membuka navigasi atau membuat postingan.

### 5.2 Alur melihat timeline

```text
Beranda → scroll postingan orang lain → like / "Lihat Detail" / "Navigasi"
```

### 5.3 Alur mencari

```text
Cari → ketik kata kunci atau pilih kartu kategori → hasil
     → buka detail atau langsung navigasi
```

### 5.4 Alur peta

```text
Peta → peta langsung tampil dengan pin tempat
     → ketuk pin → popup card di layar yang sama
     → "Lihat Detail" atau "Navigasi"
```

### 5.5 Alur membuat postingan

```text
Dock "Tambah" → cek login → Langkah 1 info tempat → Langkah 2 fasilitas
→ Langkah 3 foto → Langkah 4 titik lokasi (GPS) → Review → Kirim
→ Postingan tayang / menunggu moderasi
```

### 5.6 Alur navigasi

```text
Detail/popup → "Navigasi" → cek izin & GPS → hitung rute OSRM
→ tampilkan peta + jarak/waktu + petunjuk arah → panduan suara opsional
```

Jika GPS gagal atau izin ditolak, tampilkan pesan dan tombol coba lagi. Jangan
menggambar rute dari titik karangan.

---

## 6. Fitur Utama

### 6.1 Beranda (Timeline)

- **Header Beranda:** wordmark "Rangkul" di tengah dan ikon lonceng Notifikasi di
  kanan. Lonceng membuka layar Notifikasi (butuh login).
- Beranda adalah **timeline seperti Instagram** yang berisi postingan **orang
  lain**. Postingan milik sendiri tidak muncul di sini.
- Satu kartu = satu postingan = satu lokasi dengan satu titik peta.
- Kartu minimum menampilkan: **baris profil pemosting di atas foto**, foto sampul,
  kategori, nama tempat, ringkasan cerita, **badge fasilitas disabilitas**,
  **tanggal posting**, tombol like (ikon jempol + jumlah), **Lihat Detail**, dan
  **Navigasi**.
- Baris profil pemosting berisi avatar bulat dengan inisial nama dan nama
  pemosting, seperti header feed Instagram.
- Badge fasilitas disabilitas berada di area putih kartu dan **turun ke baris
  berikutnya bila tidak muat**. Setiap badge berisi **ikon + label teks**
  dengan warna sendiri: Ramp landai, Lift aksesibel, Toilet aksesibel, Guiding
  block, dan Parkir aksesibel. Hanya fasilitas yang tercatat yang ditampilkan;
  fasilitas yang tidak tercatat tidak ditampilkan sebagai "tidak ada".
- **Lihat Detail** dan **Navigasi** diletakkan **berdampingan di bagian bawah
  kartu**.
- Pull-to-refresh dan infinite scroll.
- **Tidak ada** kontrol urutan atau filter kategori di Beranda untuk MVP.
- Avatar pemosting memakai inisial nama; foto profil/upload avatar ditunda.
- Jarak dan rating di kartu belum diputuskan (TBD).
- Konten tambahan di Beranda belum diputuskan; jangan menambah fitur sebelum
  disepakati.

### 6.2 Cari

- Search bar untuk mencari nama tempat dan cerita.
- **Kartu kategori** (8 kategori): Wisata, Kuliner, Transportasi, Ibadah,
  Fasilitas Umum, Fasilitas Kesehatan, Pusat Perbelanjaan, dan Lainnya.
- Ketik kata kunci → kirim dari keyboard → daftar hasil.
- Ketuk kartu kategori → **langsung membuka hasil** kategori tersebut.
- Kartu kategori fasilitas **digabung ke grid kategori tempat** (2 kolom),
  dengan warna, ikon, dan label yang sama dengan badge fasilitas di kartu
  timeline. Ketuk kartu fasilitas → membuka daftar tempat yang memiliki
  fasilitas tersebut.
- Kartu **Lainnya** selalu menjadi kartu terakhir di grid.
- Hasil memakai kartu yang sama dengan Beranda.
- **Tidak ada** bottom sheet filter lanjutan; filter fasilitas hanya lewat
  kartu fasilitas di grid.
- Section tambahan seperti "Paling membantu", "Terdekat", atau "Baru" masih
  berupa ide dan belum masuk MVP.

### 6.3 Detail Tempat

- Galeri foto (maksimal 7) dalam carousel; foto pertama sebagai sampul.
- Carousel punya tombol **kiri/kanan** dan indikator `1/4`, jadi bisa dioper
  tanpa swipe.
- Nama tempat, kategori, baris pemosting (avatar inisial + nama), tanggal
  posting.
- Rating pemosting 1–5 dan badge **"Ramah Disabilitas"** bila rating ≥ 4.
- Daftar fasilitas yang dicatat; fasilitas yang tidak dicatat tidak diklaim
  "tidak ada".
- Cerita pengalaman lengkap (tidak dipotong seperti di kartu).
- Tombol like (ikon jempol + jumlah) dan tombol **"Laporkan"**. Pop up laporan
  berisi pilihan alasan **multi-checkbox** dan **keterangan tambahan opsional**;
  tombol kirim aktif setelah minimal satu alasan dipilih.
- Kolom komentar di bagian paling bawah: daftar komentar dan input tulis
  komentar. Daftar komentar dibatasi tingginya dan punya scrollbar sendiri agar
  tidak memanjang tanpa batas. Untuk sekarang masih UI awal dengan data contoh
  dan belum tersambung ke database.
- Peta lokasi dengan alternatif teks (alamat/koordinat).
- Tombol utama **"Navigasi"**.
- Pemilik postingan dapat menghapus postingannya (dari area profil, ditunda).

### 6.4 Membuat Postingan (wajib login)

- **Nama tempat** (2–120 karakter).
- **Kategori** (wajib).
- **Cerita pengalaman aksesibilitas / deskripsi** minimal **20 karakter**.
- **Rating pemosting** 1–5 bintang (wajib). Ini penilaian pengunggah, bukan
  rata-rata ulasan pengguna lain.
- **Fasilitas disabilitas** berupa checkbox: ramp, lift, toilet aksesibel,
  guiding block, parkir aksesibel, pintu otomatis, dan pintu lebar. Boleh
  dikosongkan bila belum terverifikasi.
- **Minimal satu foto, maksimal 7 foto** (JPG/PNG/WebP, maksimal 5 MB per foto).
- **Titik lokasi perangkat** dari GPS. Otomatis terbaca karena aplikasi meminta
  izin lokasi sejak awal. Pengguna dapat menggeser pin untuk koreksi.
- Pratinjau sebelum kirim; setelah kirim tampilkan status moderasi.

### 6.5 Navigasi

- Rute dihitung dari **lokasi perangkat** ke koordinat tempat.
- Peta, garis rute, petunjuk arah teks, estimasi jarak dan waktu.
- Panduan suara opsional (Text-to-Speech) yang membacakan langkah aktif.
- Rute dihitung ulang otomatis bila pengguna bergerak jauh atau menyimpang.
- Tanpa input titik awal manual dan tanpa titik contoh.
- Jika izin ditolak/GPS gagal: pesan jelas, tombol "Coba lagi", dan tautan ke
  pengaturan izin. Tidak ada rute karangan.

### 6.6 Peta

- Layar Peta langsung menampilkan **peta penuh**, bukan daftar.
- Peta berpusat pada **lokasi pengguna saat itu** dan menampilkan area di
  sekitarnya.
- Pin menandai **semua postingan `PUBLISHED`** yang ada di database.
- Ketuk pin → **popup card** muncul di atas peta, tetap di layar Peta dan tidak
  menutupi dock.
- Popup card memakai **kartu yang sama dengan timeline**: foto, kategori, nama,
  ringkasan, badge fasilitas disabilitas, tanggal posting, like, **Lihat
  Detail**, dan **Navigasi** yang berdampingan di bagian bawah.
- Ketuk area peta kosong → popup tertutup.
- Tombol "Lokasi saya" untuk kembali ke posisi perangkat.
- Pin di-cluster bila jumlahnya banyak.
- Jika tile gagal dimuat, tampilkan peringatan dan tautan ke OpenStreetMap.
- Untuk screen reader, sediakan tombol "Daftar tempat" yang membuka daftar pin
  di viewport.

### 6.7 Notifikasi

- Ikon lonceng di header Beranda membuka layar **Notifikasi**.
- Notifikasi terikat akun; tamu diarahkan ke auth gate.
- Ini notifikasi **in-app**; jenis, sumber data, dan status baca belum
  diputuskan. Jangan mengarang jenis notifikasi (like, komentar, moderasi, dsb.)
  sebelum disepakati.
- Push notification belum termasuk MVP.

### 6.8 Profil & Postingan Saya (Ditunda)

Fitur profil belum masuk MVP. Rencana saat dikerjakan:

- Nama, email, avatar/inisial, tanggal bergabung.
- Daftar postingan sendiri beserta status moderasi.
- Hapus postingan sendiri.
- Keluar dari akun.
- Pengaturan izin lokasi.

Sementara ini tab Profil boleh berupa placeholder. Auth tetap ada untuk membuat
postingan dan memberi like.

---

## 7. Kategori & Fasilitas

### 7.1 Kategori

| Label UI | Nilai kode | Catatan |
|---|---|---|
| Wisata | `wisata` | |
| Kuliner | `kuliner` | |
| Transportasi | `transportasi` | |
| Ibadah | `ibadah` | |
| Fasilitas Umum | `fasilitas-umum` | |
| Fasilitas Kesehatan | `fasilitas-kesehatan` | |
| Pusat Perbelanjaan | `pusat-perbelanjaan` | **baru di mobile**, lihat §10 |
| Lainnya | `lainnya` | |

### 7.2 Fasilitas

| Key | Label UI |
|---|---|
| `ramp` | Ramp landai |
| `lift` | Lift aksesibel |
| `accessible-toilet` | Toilet aksesibel |
| `guiding-block` | Guiding block |
| `accessible-parking` | Parkir aksesibel |
| `automatic-door` | Pintu otomatis |
| `wide-entrance` | Pintu lebar |

Badge di kartu timeline dan kartu fasilitas di grid Cari memakai lima fasilitas
pertama di tabel ini. Pintu otomatis dan pintu lebar tetap dicatat dan tampil di
halaman detail.

Fasilitas yang tidak dicentang berarti **belum diverifikasi**, bukan berarti
tidak tersedia. Jangan menampilkan tanda silang merah untuk fasilitas yang tidak
dipilih.

---

## 8. Status Postingan

| Status | Arti | Tampil publik |
|---|---|---|
| `PUBLISHED` | Lolos moderasi / moderasi mati | Ya |
| `PENDING` | Menunggu tinjauan | Tidak; hanya pemilik |
| `REJECTED` | Ditolak moderasi | Tidak; hanya pemilik |
| `ARCHIVED` | Diarsipkan/dihapus | Tidak |

Postingan baru yang lolos moderasi langsung tayang. Jika moderasi AI aktif dan
hasilnya meragukan, postingan ditahan `PENDING`.

---

## 9. Kebutuhan Non-Fungsional

| Aspek | Target MVP |
|---|---|
| Aksesibilitas | WCAG 2.2 AA yang relevan untuk mobile; target sentuh ≥ 48 dp; teks bisa diperbesar 200%; TalkBack & VoiceOver lolos |
| Performa | Cold start < 3 detik di perangkat menengah; feed 60 fps; gambar lazy-load |
| Jaringan | Feed dan detail tahan jaringan lambat; error state jelas saat offline |
| Keamanan | Auth Supabase; RLS; tidak ada service role key di client |
| Privasi | Lokasi hanya dipakai saat dibutuhkan; jelaskan sebelum meminta izin |
| Ukuran app | Tanpa Google Maps SDK; peta memakai tile OSM |
| Bahasa | Seluruh UI bahasa Indonesia; format tanggal `id-ID` |
| Perangkat | Android 8+ dan iOS 15+ (target awal) |

---

## 10. Perbedaan dengan Web (Hasil Bedah)

Ini delta yang harus disadari karena mobile tidak menyalin web sepenuhnya.

| Hal | Web (`docs-contoh`) | Mobile | Keputusan |
|---|---|---|---|
| Cakupan fitur | 3 fitur: tempat, komunitas, volunteer | Hanya Jelajahi + navigasi | ✅ final untuk MVP |
| Kategori | 7 (tanpa Pusat Perbelanjaan) | 8 (dengan Pusat Perbelanjaan) | ⚠️ perlu enum baru `SHOPPING` |
| Panjang cerita | Minimal 40 karakter | Minimal 20 karakter | ⚠️ longgarkan validasi server |
| Jumlah foto | Maksimal 4 | Maksimal 7 | ⚠️ longgarkan validasi server |
| Titik lokasi | Peta atau koordinat manual | GPS perangkat + koreksi pin | ✅ mobile |
| Pintu masuk | Tidak ada pemilihan pintu | Tidak ada | ✅ sama |
| Ulasan | Tidak dipakai | Tidak ada | ✅ sama |
| Isi Home | Semua postingan publik | Hanya postingan orang lain | ✅ keputusan mobile |
| Urutan feed | Paling membantu, lalu terbaru | Terbaru, tanpa kontrol urutan di MVP | ⚠️ keputusan mobile |
| Peta | Halaman detail rute | Layar Peta penuh + pin + popup card | ✅ keputusan mobile |
| Profil | Halaman profil lengkap | Ditunda | ⚠️ post-MVP |
| Rating | Rating pemosting 1–5 | Sama | ✅ sama |
| Tampilan | Web responsif | Mobile native | ✅ |

**Catatan:** jika backend yang dipakai adalah backend web yang sudah ada, tiga
delta ⚠️ memerlukan migrasi/penyesuaian server. Jika tidak ingin mengubah backend,
kembalikan aturan mobile ke aturan web (7 kategori, 40 karakter, 4 foto).

---

## 11. Kriteria Penerimaan MVP

MVP dianggap selesai jika semua poin ini bisa didemonstrasikan:

- [ ] Pengguna tamu bisa membuka Beranda dan melihat timeline postingan
      `PUBLISHED` dari pengguna lain.
- [ ] Postingan milik sendiri tidak muncul di Beranda.
- [ ] Beranda punya header dengan wordmark di tengah dan ikon lonceng Notifikasi
      di kanan.
- [ ] Ikon lonceng membuka layar Notifikasi (tamu diarahkan ke auth gate).
- [ ] Kartu Beranda punya baris profil pemosting di atas foto, foto, kategori,
      nama, cerita, badge fasilitas disabilitas berlabel teks dalam satu baris,
      tanggal posting, like (ikon jempol), serta **Lihat Detail** dan
      **Navigasi** yang berdampingan di bagian bawah kartu.
- [ ] Pengguna bisa mencari lewat kata kunci, kartu kategori tempat, dan kartu
      kategori fasilitas.
- [ ] Ketuk kartu kategori tempat langsung membuka hasil kategori tersebut.
- [ ] Ketuk kartu kategori fasilitas membuka daftar tempat yang menyediakan
      fasilitas tersebut.
- [ ] Kartu kategori tempat dan fasilitas berada dalam satu grid; kartu
      Lainnya berada di posisi terakhir.
- [ ] Pengguna bisa membuka detail dan melihat pemosting, carousel foto (dengan
      tombol kiri/kanan), nama, kategori, fasilitas, cerita, like, serta tombol
      laporkan.
- [ ] Pop up laporkan punya alasan multi-checkbox dan keterangan tambahan
      opsional.
- [ ] Halaman detail punya kolom komentar dengan daftar terbatas tinggi dan
      scrollbar sendiri (UI awal).
- [ ] Pengguna bisa memberi like setelah login.
- [ ] Pengguna bisa mendaftar, masuk, dan keluar.
- [ ] Pengguna login bisa membuat postingan dengan nama, kategori, cerita ≥ 20
      karakter, rating, fasilitas, 1–7 foto, dan titik GPS.
- [ ] Postingan baru tampil di Beranda pengguna lain setelah `PUBLISHED`.
- [ ] Layar Peta langsung menampilkan peta berpusat di lokasi pengguna + pin
      postingan.
- [ ] Ketuk pin menampilkan popup card tanpa berpindah layar.
- [ ] Popup memakai kartu yang sama dengan timeline dan menyediakan like,
      badge fasilitas, tanggal posting, **Lihat Detail**, serta **Navigasi**.
- [ ] Pengguna bisa menavigasi dari lokasi perangkat ke titik tempat.
- [ ] Jika GPS/izin gagal, aplikasi menampilkan pesan dan tombol coba lagi.
- [ ] Semua layar lolos checklist `accessibility.md`.
- [ ] `flutter analyze` dan `flutter test` lolos.

---

## 12. Metrik Keberhasilan (Sederhana)

Untuk MVP, ukur yang bisa diukur tanpa infrastruktur berat:

| Metrik | Target awal |
|---|---|
| Postingan dibuat per minggu | ≥ 10 dari penguji |
| Rasio buka detail → tekan navigasi | ≥ 30% |
| Postingan dengan ≥ 1 foto | 100% |
| Postingan dengan ≥ 3 fasilitas terisi | ≥ 50% |
| Waktu membuat postingan | < 3 menit |
| Crash-free session | ≥ 99% |

---

## 13. Keputusan Terbuka

| Topik | Status | Catatan |
|---|---|---|
| Backend | **Diusulkan** pakai Supabase yang sama dengan web | Perlu konfirmasi pemilik backend |
| Kategori Pusat Perbelanjaan | Terbuka | Butuh enum `SHOPPING` atau map ke `FASILITAS_UMUM` |
| Batas foto 7 | Terbuka | Butuh perubahan validasi & storage |
| Urutan feed default | Terbuka | Mobile memilih Terbaru; web Paling membantu |
| Konten tambahan Beranda | Terbuka | Header sudah diputuskan; konten lain belum |
| Section tambahan di Cari | Terbuka | Ide "Paling membantu"/"Terdekat"/"Baru" |
| Isi dan sumber notifikasi | Terbuka | Lonceng sudah diputuskan; jenis & data belum |
| Badge notifikasi | Terbuka | Jumlah/belum dibaca belum diputuskan |
| Radius/zoom awal peta | Terbuka | Angka radius belum ditentukan |
| Label like | Terbuka | "Suka", "Membantu", atau hanya ikon jempol + angka |
| Profil pengguna | Ditunda | Tab boleh placeholder |
| Filter fasilitas | Ditunda | Tidak masuk MVP |
| Komentar | Ditunda | Tidak ada di MVP |
| Notifikasi push | Ditunda | Butuh FCM/APNs |
| Mode gelap | Ditunda | Light-first |
| Offline penuh | Ditunda | Cache baca saja |
| Peta produksi | Terbuka | Tile OSM publik hanya untuk pengembangan |
| OSRM produksi | Terbuka | Endpoint publik punya rate limit |
