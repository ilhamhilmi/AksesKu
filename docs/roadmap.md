# Roadmap Implementasi

> **Status:** rencana MVP, direvisi 2 November 2026
> **Produk:** [`about.md`](./about.md) · **Arsitektur:** [`architecture.md`](./architecture.md)

Dokumen ini mengurutkan pekerjaan dari kondisi project saat ini sampai MVP yang
bisa didemokan. Setiap fase punya definisi selesai yang bisa dicek.

---

## 1. Kondisi Saat Ini

| Item | Status |
|---|---|
| Project Flutter | ✅ ada, SDK ^3.13.5 |
| Design system (warna, font, spacing, theme) | ✅ selesai |
| Dock shell 5 tab | ✅ kerangka; Beranda, Peta, Profil masih canvas kosong |
| Font Lexend, Plus Jakarta Sans, JetBrains Mono | ✅ terdaftar |
| Model kategori 8 item | ✅ `lib/models/place_category.dart` |
| Halaman Cari | 🟡 UI awal ada, belum terhubung data |
| Halaman fitur lain | ⬜ belum ada |
| Dependency Supabase / peta / lokasi | ✅ Supabase; peta & lokasi ⬜ |
| Dokumentasi produk & teknis | ✅ dokumen ini |

Artinya: fondasi visual dan satu layar UI sudah ada, tetapi aplikasi belum bisa
menampilkan data nyata.

---

## 2. Ringkasan Fase

| Fase | Fokus | Status |
|---|---|---|
| 0 | Fondasi desain & dokumen | ✅ selesai |
| 1 | Fondasi aplikasi (dependency, config, router, model) | ⬜ berikutnya |
| 2 | Auth minimal | ⬜ |
| 3 | Beranda, Notifikasi & Cari | ⬜ |
| 4 | Peta + popup pin | ⬜ |
| 5 | Detail tempat & galeri | ⬜ |
| 6 | Tambah postingan & upload | ⬜ |
| 7 | Navigasi | ⬜ |
| 8 | Like & polish | ⬜ |
| 9 | Aksesibilitas, pengujian, rilis | ⬜ |

Profil pengguna **tidak masuk fase MVP**; cukup placeholder.

---

## 3. Detail Fase

### Fase 0 — Fondasi desain & dokumen ✅

- [x] Token warna, font, spacing, radius, shadow, motion.
- [x] Theme Material 3.
- [x] Dock shell.
- [x] Model `PlaceCategory` 8 kategori.
- [x] UI awal Cari.
- [x] Dokumen produk, arsitektur, data, layar, aksesibilitas, roadmap.

**Selesai jika:** `flutter analyze` lolos dan aplikasi bisa dibuka.

---

### Fase 1 — Fondasi aplikasi

**Tujuan:** aplikasi punya struktur, konfigurasi, routing, dan model.

- [ ] Tambahkan dependency: `flutter_riverpod`, `go_router`, `supabase_flutter`,
      `dio`, `flutter_map`, `latlong2`, `geolocator`, `permission_handler`,
      `image_picker`, `flutter_image_compress`, `cached_network_image`,
      `flutter_tts`, `shared_preferences`, `flutter_secure_storage`, `intl`.
      Opsional: `wakelock_plus` untuk layar Navigasi.
- [ ] Buat `lib/app/` (`app.dart`, `router.dart`, `bootstrap.dart`).
- [ ] Buat `lib/core/config/env.dart` + `config/dev.example.json`.
- [ ] Buat `lib/core/errors/` dan `lib/core/formatting/`.
- [ ] Buat `lib/shared/widgets/` dasar: `AppButton`, `AppTextField`,
      `EmptyState`, `ErrorState`, `LoadingSkeleton`, `ConfirmSheet`.
- [ ] Pindah `DockShell` ke `go_router` (bukan index lokal).
- [ ] Buat model `domain` awal: `PlaceSummary`, `PlaceDetail`, `PlacePin`,
      `AppFailure`.
- [ ] Tambahkan aturan lint tambahan (prefer const, avoid print).
- [ ] Buat fake repository untuk test.

**Selesai jika:**

- [ ] Aplikasi bisa berpindah 5 tab lewat router.
- [ ] `flutter analyze` bersih.
- [ ] Ada test widget untuk dock/router.
- [ ] `config/dev.example.json` terdokumentasi.

---

### Fase 2 — Auth minimal

**Tujuan:** pengguna bisa masuk/daftar dan sesi bertahan, tanpa layar profil
penuh.

- [ ] Inisialisasi Supabase di `bootstrap.dart`.
- [ ] `AuthRepository`: sign up, sign in, sign out, current user.
- [ ] `authProvider` + `authStateChanges`.
- [ ] Layar Masuk & Daftar.
- [ ] Auth gate bottom sheet untuk Tambah dan like.
- [ ] Guard route `/tambah`.
- [ ] Error mapping auth ke pesan Indonesia.
- [ ] Placeholder tab Profil (belum fitur penuh).

**Selesai jika:**

- [ ] Tamu bisa menjelajah tanpa login.
- [ ] Tamu yang menekan Tambah/like diarahkan ke login lalu kembali.
- [ ] Sesi bertahan setelah app ditutup.
- [ ] Logout tersedia di placeholder/mini menu.

---

### Fase 3 — Beranda, Notifikasi & Cari

**Tujuan:** timeline dan pencarian menampilkan data nyata.

#### Beranda

- [ ] Buat view `place_feed`.
- [ ] `FeedRepository`: fetch page, refresh, pagination.
- [ ] `feedProvider`: kirim `created_by=neq.<uid>` bila login.
- [ ] Layar Beranda: header wordmark "Rangkul" di tengah + ikon lonceng kanan.
- [ ] Timeline postingan orang lain.
- [ ] `PlaceCard`: foto, kategori, nama, ringkasan, like (jempol) + count,
      **Lihat Detail**, **Navigasi**.
- [ ] Pull-to-refresh + infinite scroll.
- [ ] Skeleton, empty, error, offline.

#### Notifikasi

- [ ] Route `/notifikasi` + layar daftar notifikasi.
- [ ] Lonceng membuka layar; tamu diarahkan ke auth gate.
- [ ] State loading, empty, error.
- [ ] Isi/jenis notifikasi ditandai TBD, jangan dikarang.

#### Cari

- [ ] Search bar (label persisten) + tombol Cari.
- [ ] Grid kartu kategori 2 kolom × 8.
- [ ] Ketuk kategori → **langsung** hasil kategori.
- [ ] Query → hasil pencarian.
- [ ] Hasil memakai `PlaceCard`.
- [ ] Empty state "tidak ada hasil".

**Selesai jika:**

- [ ] Beranda punya header dengan lonceng Notifikasi.
- [ ] Beranda menampilkan postingan nyata/seed dan tidak menampilkan postingan
      sendiri.
- [ ] Like, Lihat Detail, dan Navigasi ada di kartu.
- [ ] Lonceng membuka layar Notifikasi.
- [ ] Pencarian kata kunci dan kategori mengubah hasil.
- [ ] Ketuk kartu kategori langsung membuka hasil tanpa langkah tambahan.
- [ ] Pagination tidak duplikat.
- [ ] Ada test widget kartu, header, kategori, dan empty state.

---

### Fase 4 — Peta + popup pin

**Tujuan:** layar Peta seperti Google Maps dengan pin dari database.

- [ ] Buat view `place_pins`.
- [ ] `MapRepository`: fetch **semua** pin `PUBLISHED` (belum filter viewport).
- [ ] `flutter_map` + tile OSM + atribusi.
- [ ] Layar Peta penuh + dock tetap terlihat.
- [ ] Kamera awal berpusat di lokasi pengguna, menampilkan area di sekitarnya.
- [ ] Render pin `PUBLISHED`; cluster jika > 100.
- [ ] Ketuk pin → popup card memakai `PlaceCard` yang sama dengan Beranda
      (foto, kategori, nama, ringkasan, like).
- [ ] Popup punya **Lihat Detail**, **Navigasi**, dan tombol tutup.
- [ ] Ketuk area kosong → popup tertutup.
- [ ] Tombol "Lokasi saya" untuk kembali ke posisi pengguna.
- [ ] Tombol "Daftar tempat" untuk screen reader.
- [ ] State tile gagal / tidak ada pin.

**Selesai jika:**

- [ ] Peta langsung tampil, bukan daftar.
- [ ] Peta berpusat di lokasi pengguna.
- [ ] Pin muncul di koordinat yang benar.
- [ ] Popup memakai kartu yang sama dengan timeline.
- [ ] Popup muncul tanpa pindah layar dan tidak menutupi dock.
- [ ] Popup bisa ditutup dengan tombol dan ketuk luar.
- [ ] Diuji di perangkat nyata.

---

### Fase 5 — Detail tempat & galeri

**Tujuan:** pengguna bisa menilai tempat sebelum berangkat.

- [ ] `PlaceDetailRepository` (fetch by id).
- [ ] Layar Detail: galeri, info, rating, badge, fasilitas, peta kecil.
- [ ] Galeri full screen dengan tombol navigasi foto.
- [ ] Peta kecil + alternatif teks (alamat/koordinat).
- [ ] Tombol sticky "Navigasi" + like.
- [ ] Banner status untuk postingan sendiri.
- [ ] Menu hapus untuk pemilik.
- [ ] Deep link `/tempat/:id`.

**Selesai jika:**

- [ ] Detail bisa dibuka dari Beranda, Cari, Peta, dan deep link.
- [ ] Foto bisa dioper tanpa gesture.
- [ ] Rating dan fasilitas terbaca screen reader.
- [ ] Postingan tidak ditemukan punya layar jelas.

---

### Fase 6 — Tambah postingan & upload

**Tujuan:** pengguna bisa berkontribusi.

- [ ] `CreatePlaceDraft` + validasi per langkah.
- [ ] Stepper 5 langkah.
- [ ] Rating selector aksesibel (tombol bintang).
- [ ] Checkbox fasilitas + teks bantuan.
- [ ] `image_picker` + kompresi + validasi 7 foto/5 MB.
- [ ] Upload ke Supabase Storage (`{userId}/{uuid}.{ext}`).
- [ ] Edge Function `create-place` (validasi, moderasi, transaksi).
- [ ] Preview + kirim + state sukses/gagal.
- [ ] Konfirmasi buang draft.

**Selesai jika:**

- [ ] Postingan baru muncul di Beranda pengguna lain setelah `PUBLISHED`.
- [ ] Foto gagal upload menampilkan error yang bisa dicoba ulang.
- [ ] Draft tidak hilang saat pindah langkah.
- [ ] Validasi client & server konsisten.
- [ ] Integration test: login → buat → lihat Beranda.

---

### Fase 7 — Navigasi

**Tujuan:** fitur pembeda utama berfungsi.

- [ ] `LocationService` + alur izin.
- [ ] `OsrmClient`: `routed-foot`, timeout 8 detik, cache 5 menit.
- [ ] Layar Navigasi: peta rute, panel jarak/waktu, daftar langkah.
- [ ] Perhitungan ulang rute (150 m / 60 m).
- [ ] Tombol "Ikuti lokasi".
- [ ] Panduan suara opsional (`flutter_tts`).
- [ ] State GPS ditolak/gagal + tombol coba lagi.
- [ ] Peringatan tile gagal.

**Selesai jika:**

- [ ] Rute tergambar dari lokasi perangkat ke tempat.
- [ ] Langkah teks dan jarak/waktu tampil.
- [ ] GPS gagal tidak menghasilkan rute karangan.
- [ ] Panduan suara bisa dinyalakan/dimatikan.
- [ ] Diuji di perangkat nyata.

---

### Fase 8 — Like & polish

- [ ] RPC `toggle_place_like` + optimistic update.
- [ ] Auth gate untuk like.
- [ ] Sinkronisasi jumlah like antara Beranda, Detail, dan popup Peta.
- [ ] Format tanggal/jarak `id-ID`.
- [ ] Placeholder Profil + logout.
- [ ] Rapikan copy bahasa Indonesia.
- [ ] Hapus kontrol/IF yang belum diputuskan.

**Selesai jika:**

- [ ] Like bertahan setelah app dibuka ulang.
- [ ] Jumlah like konsisten di semua layar.
- [ ] Tidak ada fitur TBD yang setengah jadi.
- [ ] Placeholder profil jelas, bukan layar palsu.

---

### Fase 9 — Aksesibilitas, pengujian, rilis

- [ ] Audit checklist `accessibility.md` per layar.
- [ ] Uji TalkBack & VoiceOver.
- [ ] Uji text scale 200%.
- [ ] Uji switch access/keyboard.
- [ ] Uji offline & jaringan lambat.
- [ ] Perbaiki temuan kritis.
- [ ] Siapkan ikon app, splash, nama package, versi.
- [ ] Build release Android (dan iOS bila ada akun).
- [ ] Dokumentasi diperbarui.

**Selesai jika:**

- [ ] Tidak ada temuan aksesibilitas kritis.
- [ ] `flutter analyze` dan `flutter test` bersih.
- [ ] Build release bisa dipasang dan dibuka.
- [ ] Demo end-to-end berhasil.

---

## 4. Urutan yang Disarankan per Minggu

| Minggu | Fokus |
|---|---|
| 1 | Fase 1: dependency, router, config, shared widgets |
| 2 | Fase 2: auth minimal, auth gate |
| 3 | Fase 3: Beranda, header + lonceng, Notifikasi, Cari, kategori |
| 4 | Fase 4: Peta, pin, popup |
| 5 | Fase 5: Detail, galeri |
| 6 | Fase 6: form Tambah, upload |
| 7 | Fase 7: GPS, rute, Navigasi |
| 8 | Fase 8–9: like, polish, audit aksesibilitas, rilis |

---

## 5. Definition of Done

Setiap PR/fitur:

- [ ] `flutter analyze` lolos.
- [ ] `flutter test` lolos.
- [ ] Tidak ada `print` atau `dynamic` baru tanpa alasan.
- [ ] State loading, empty, error, success ada.
- [ ] Bisa dipakai dengan TalkBack/VoiceOver.
- [ ] Target sentuh ≥ 48 dp.
- [ ] Text scale 200% tidak merusak layout.
- [ ] Otorisasi/validasi tidak hanya di client.
- [ ] Tidak ada secret di repo.
- [ ] Dokumentasi diperbarui jika mengubah arsitektur/data/alur.

---

## 6. Matriks Pengujian Rilis

| Skenario | Android | iOS |
|---|---|---|
| Install & buka pertama kali | ☐ | ☐ |
| Izin lokasi: izinkan | ☐ | ☐ |
| Izin lokasi: tolak | ☐ | ☐ |
| Izin lokasi: tolak permanen | ☐ | ☐ |
| Beranda menampilkan postingan orang lain | ☐ | ☐ |
| Header Beranda: wordmark tengah + lonceng kanan | ☐ | ☐ |
| Lonceng → layar Notifikasi | ☐ | ☐ |
| Postingan sendiri tidak muncul di Beranda | ☐ | ☐ |
| Like dari Beranda/Detail/Popup | ☐ | ☐ |
| Cari via kata kunci | ☐ | ☐ |
| Cari via kartu kategori langsung membuka hasil | ☐ | ☐ |
| Peta berpusat di lokasi pengguna | ☐ | ☐ |
| Peta menampilkan pin | ☐ | ☐ |
| Tap pin → popup dengan kartu yang sama seperti timeline | ☐ | ☐ |
| Popup → Detail | ☐ | ☐ |
| Popup → Navigasi | ☐ | ☐ |
| GPS mati saat navigasi | ☐ | ☐ |
| Offline saat Beranda | ☐ | ☐ |
| Offline saat kirim postingan | ☐ | ☐ |
| Foto dari kamera/galeri | ☐ | ☐ |
| Upload 7 foto | ☐ | ☐ |
| Text scale 200% | ☐ | ☐ |
| TalkBack/VoiceOver | ☐ | ☐ |
| Deep link tempat | ☐ | ☐ |

---

## 7. Risiko & Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Backend belum punya Edge Function | Fase 6 tertunda | Buat function lebih awal |
| Enum `SHOPPING` ditolak | Kategori berubah | Fallback ke `FASILITAS_UMUM` |
| Batas 7 foto ditolak | UI berubah | Fallback 4 foto |
| View `place_pins` belum ada | Peta kosong | Buat view sebelum Fase 4 |
| Semua pin terlalu banyak | Peta lambat | Cluster; siapkan filter viewport |
| Sumber notifikasi belum jelas | Layar kosong | Tampilkan empty state; jangan karang data |
| Tile OSM diblokir/rate limit | Peta kosong | Siapkan provider tile alternatif |
| OSRM publik down | Navigasi gagal | Error jelas; siapkan fallback |
| GPS tidak akurat di dalam ruangan | Rute aneh | Tampilkan akurasi; izinkan koreksi pin |
| Profil belum ada | Logout tidak jelas | Sediakan mini menu/placeholder |
| Waktu pengembangan mepet | Fitur setengah jadi | Kunci MVP: Beranda, Cari, Peta, Detail, Tambah, Navigasi |
| Audit aksesibilitas terlambat | Rilis tertunda | Audit per layar, bukan di akhir |

---

## 8. Backlog Setelah MVP

- Profil pengguna + postingan saya + hapus postingan.
- Komentar dan diskusi pada postingan.
- Simpan/favorit tempat.
- Filter fasilitas.
- Section "Paling membantu"/"Terdekat"/"Baru" di Cari.
- Notifikasi push.
- Mode gelap.
- Offline penuh + antrean upload.
- Filter jarak ("dalam 5 km").
- Laporan konten.
- Integrasi komunitas & volunteer dari web.
- Dukungan bahasa Inggris.
