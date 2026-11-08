# Dokumentasi Rangkul Mobile

Folder ini adalah sumber kebenaran untuk produk, arsitektur, data, layar, dan
aksesibilitas **Rangkul Mobile** — aplikasi Flutter yang mengambil fitur
**Jelajahi** dari web [Rangkul](https://rangkuldisabilitas.vercel.app).

> **Status:** draf perencanaan. Sebagian dokumen menggambarkan target MVP, bukan
> kode yang sudah ada. Lihat tabel status di bawah.
> **Terakhir diperbarui:** 8 November 2026

> **Jangan sentuh proyek `rangkul-inception`.** Aplikasi ini memakai database
> Supabase yang sama dengan [`rangkul-inception`](../rangkul-inception), tetapi
> repo itu milik tim lain dan sedang dalam penjurian. Jangan mengubah file di
> sana, dan jangan melakukan operasi Git/GitHub apa pun terhadapnya — termasuk
> commit, push, force-push, revert, atau menjalankan migrasi Prisma dari folder
> tersebut. Semua perubahan database dari sisi mobile harus dibahas dengan
> pemilik proyek itu lebih dulu.

---

## 1. Peta Dokumen

| Dokumen | Isi | Status |
|---|---|---|
| [`about.md`](./about.md) | Ringkasan produk, masalah, pengguna, ruang lingkup, alur, dan kriteria MVP | ✅ lengkap |
| [`architecture.md`](./architecture.md) | Stack Flutter, struktur folder, routing, state, data layer, peta, auth, testing | ✅ target MVP |
| [`data-model.md`](./data-model.md) | Entitas, enum, aturan validasi, RLS, dan kontrak API | ✅ target MVP |
| [`screens.md`](./screens.md) | Information architecture, spesifikasi tiap layar, state, dan alur UX | ✅ target MVP |
| [`accessibility.md`](./accessibility.md) | Standar dan checklist aksesibilitas mobile | ✅ wajib |
| [`design-system.md`](./design-system.md) | Token warna, font, spacing, radius, motion, dan pola komponen | ✅ mengikuti kode |
| [`roadmap.md`](./roadmap.md) | Urutan implementasi, task, definition of done, dan risiko | ✅ target MVP |

Dokumen referensi web ada di [`../docs-contoh/`](../docs-contoh/) dan **tidak
diedit**. Anggap folder itu arsip; jika berbeda dengan dokumen di folder ini,
dokumen mobile yang berlaku.

---

## 2. Urutan Membaca

1. **Produk** — `about.md` untuk tahu apa yang dibangun dan apa yang tidak.
2. **Layar** — `screens.md` untuk tahu tampilan dan alurnya.
3. **Arsitektur** — `architecture.md` untuk tahu cara membangunnya.
4. **Data** — `data-model.md` untuk tahu bentuk data dan API.
5. **Aksesibilitas** — `accessibility.md` sebelum menulis UI.
6. **Roadmap** — `roadmap.md` untuk urutan pengerjaan.

---

## 3. Batas Proyek

**Termasuk MVP mobile:**

- **Beranda**: timeline postingan orang lain, seperti Instagram; header dengan
  wordmark di tengah dan lonceng Notifikasi di kanan.
- **Kartu postingan**: foto, nama tempat, kategori, ringkasan, like (ikon
  jempol), **Lihat Detail**, dan **Navigasi**.
- **Cari**: search bar + kartu kategori (8 kategori); ketuk kartu langsung
  membuka hasil.
- **Detail**: foto, rating pemosting, fasilitas, peta, navigasi.
- **Peta**: peta penuh berpusat di lokasi pengguna, pin semua postingan, dan
  popup card yang memakai kartu yang sama dengan timeline.
- **Notifikasi in-app**: lonceng di Beranda membuka layar Notifikasi; isi
  notifikasi belum diputuskan.
- **Tambah**: nama, kategori, cerita, rating, fasilitas, foto, GPS.
- **Like** pada postingan.
- **Navigasi** dari lokasi perangkat ke titik tempat.
- **Auth minimal** (masuk/daftar/keluar) untuk Tambah, like, dan notifikasi.

**Tidak termasuk MVP mobile:**

- **Profil pengguna dan postingan saya** — ditunda.
- Direktori komunitas.
- Volunteer dan dashboard penyelenggara.
- Dashboard admin dan antrean moderasi.
- Filter fasilitas / bottom sheet filter lanjutan.
- Section tambahan di Cari ("Paling membantu", "Terdekat", "Baru").
- Ulasan pengguna, komentar, follow, dan chat.
- Notifikasi push dan email transaksional.

Fitur di luar daftar pertama sengaja ditunda. Jangan menambahkannya tanpa
memperbarui `about.md` lebih dulu.

---

## 4. Konvensi Dokumen

- Bahasa prosa: **Indonesia**. Nama kode, tabel, kolom, enum, dan tipe:
  **Inggris**.
- Istilah UI memakai bahasa Indonesia yang dilihat pengguna
  (mis. "Beranda", "Cari", "Lihat Detail", "Navigasi", "Tambah postingan").
- Setiap keputusan yang belum final ditulis di bagian **Keputusan terbuka**,
  bukan disebar sebagai asumsi.
- Jika kode berbeda dari dokumen, perbaiki salah satunya di PR yang sama.
  Dokumen ini yang diperbarui lebih dulu untuk perubahan produk/arsitektur.
- Jangan menyalin token warna hex ke dokumen lain; rujuk
  [`design-system.md`](./design-system.md).

---

## 5. Glosarium

| Istilah | Arti |
|---|---|
| **Postingan** | Satu baris `places` buatan pengguna; mewakili satu lokasi. |
| **Pemosting** | Pengguna yang membuat postingan. |
| **Rating pemosting** | Nilai 1–5 dari pemosting, bukan rata-rata ulasan. |
| **Fasilitas** | Ramp, lift, toilet aksesibel, guiding block, parkir aksesibel, pintu otomatis, pintu lebar. |
| **Like (jempol)** | Tombol suka pada postingan; di web disebut "Paling membantu". |
| **Popup card** | Kartu ringkasan yang muncul saat pin peta ditekan; memakai kartu yang sama dengan timeline, tanpa pindah layar. |
| **Notifikasi** | Layar in-app yang dibuka dari lonceng di header Beranda. |
| **Rute** | Geometri OSRM dari lokasi perangkat ke koordinat tempat. |
| **Auth gate** | Dialog/lembar yang muncul saat tamu mencoba aksi yang butuh login. |
| **MVP** | Cakupan minimum yang didemokan dan diuji pengguna. |

---

## 6. Sumber Kebenaran

Urutan prioritas saat terjadi konflik:

1. `docs/about.md` — ruang lingkup produk.
2. `docs/data-model.md` — bentuk data dan kontrak API.
3. `docs/architecture.md` — keputusan teknis.
4. `docs/screens.md` — perilaku layar.
5. `docs/accessibility.md` — batas minimal aksesibilitas.
6. `docs/design-system.md` — token visual.
7. Kode di `lib/`.

Dokumen web di `docs-contoh/` hanya referensi historis.

---

## 7. Temuan Awal dari Kode

Hasil bedah singkat kondisi repo saat dokumen ini disusun:

| Temuan | Dampak | Tindakan |
|---|---|---|
| Dock memakai label Inggris (`Home`, `Search`, `Create`, `Maps`, `Profile`) | UI tidak konsisten dengan bahasa Indonesia | Ganti ke Beranda/Cari/Tambah/Peta/Profil saat layar diisi |
| Shell masih memakai `IndexedStack` + index lokal | Deep link & guard auth belum bisa | Pindah ke `go_router` di Fase 1 |
| Search field hanya memakai `hintText` | Placeholder bukan label; screen reader kurang jelas | Tambah label persisten/semantik |
| `AppTheme.light` memakai `AppColors.line` untuk border input & tombol outline | Kontras border < 3:1 | Ganti ke `lineStrong` (lihat `accessibility.md`) |
| Halaman Cari baru UI, tombol Cari menampilkan snackbar | Belum ada data nyata | Sambungkan ke repository di Fase 3 |
| Supabase, peta, dan lokasi sudah ditambahkan | Fitur baca data & Navigasi sudah jalan | Navigasi memakai `flutter_map` + tile OSM + rute OSRM |
| Model `PlaceCategory` sudah 8 kategori | Selaras dengan `about.md` | Tambah mapping DB di data layer |

Temuan ini bukan blocker desain; semuanya sudah masuk roadmap.
