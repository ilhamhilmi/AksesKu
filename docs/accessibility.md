# Aksesibilitas Mobile

> **Status:** wajib untuk semua layar, 2 November 2026
> **Acuan:** WCAG 2.2 AA (prinsip yang relevan untuk mobile) + kebiasaan
> TalkBack/VoiceOver + target sentuh Android/iOS.

AksesKu ditujukan untuk penyandang disabilitas, terutama disabilitas gerak fisik.

Dokumen ini adalah target dan checklist, bukan pernyataan bahwa seluruh layar
telah lulus audit aksesibilitas pada perangkat nyata.
Aksesibilitas bukan polish akhir; ia bagian dari definisi selesai.

---

## 1. Prinsip

1. **Bisa dipakai tanpa gestur rumit.** Semua aksi punya alternatif tombol.
2. **Bisa dipakai tanpa melihat peta.** Selalu ada teks dan langkah arah.
3. **Bisa dipakai dengan satu tangan.** Aksi utama di jangkauan bawah.
4. **Tidak bergantung warna.** Status selalu punya ikon dan teks.
5. **Tidak bergantung waktu.** Tidak ada timeout yang memaksa pengguna cepat.
6. **Bisa diperbesar.** Layout tidak rusak pada text scale 200%.

---

## 2. Target Ukuran & Jarak

| Elemen | Minimum |
|---|---|
| Target sentuh | 48×48 dp |
| Jarak antar target | 8 dp |
| Tinggi tombol utama | 56 dp (sudah di theme) |
| Ikon dalam tombol | 24 dp |
| Teks body | 16 sp |
| Teks minimum | 12 sp (hanya metadata) |
| Lebar baca | 68 karakter |

Aturan:

- Jika ikon kecil, perbesar area sentuh dengan `InkWell`/`SizedBox`, bukan
  mengecilkan ikon.
- Jangan menaruh target sentuh di tepi layar tanpa padding.
- Tombol aksi utama (Navigasi, Kirim) harus berada di area jangkauan ibu jari.

---

## 3. Teks & Visual

- Kontras teks normal ≥ 4.5:1; teks besar ≥ 3:1; komponen UI ≥ 3:1.
- Jangan memakai amber terang sebagai teks di atas putih.
- Border input memakai `AppColors.lineStrong` (≥ 3:1), bukan `line`.
- Hormati pengaturan ukuran teks sistem. Jangan memakai `TextScaler.noScaling`
  kecuali untuk ikon dekoratif.
- Hindari teks terpotong: gunakan `maxLines` + `overflow` yang disengaja, atau
  biarkan membungkus.
- Jangan memakai teks kapital penuh untuk paragraf.
- Jangan memakai animasi berkedip > 3 kali per detik.

### 3.1 Reduce motion

```dart
final reduceMotion = MediaQuery.disableAnimationsOf(context);
final duration = reduceMotion ? Duration.zero : AppMotion.base;
```

- Animasi dock, sheet, dan transisi halaman harus menghormati setting ini.
- Jangan menghilangkan feedback total; ganti dengan perubahan instan.

---

## 4. Screen Reader

### 4.1 Semantik dasar

- Setiap tombol punya label aksi, bukan hanya ikon.
- Gambar konten punya `semanticLabel`; gambar dekoratif `excludeFromSemantics`.
- Gabungkan elemen kartu menjadi satu grup:

```dart
Semantics(
  container: true,
  button: true,
  label: '${place.name}, ${place.category.label}, '
      'rating ${place.posterRating} dari 5, '
      'disukai ${place.likeCount} orang',
  child: PlaceCard(place: place),
)
```

- Gunakan `SemanticsService.announce` untuk perubahan async penting (hasil
  pencarian, rute dihitung, konfirmasi kirim).
- Jangan mengumumkan setiap karakter saat mengetik.

### 4.2 Urutan fokus

- Urutan baca mengikuti visual: judul → isi → aksi.
- Gunakan `FocusTraversalGroup` pada form dan `autofocus` hanya di layar yang
  memang membutuhkan.
- Saat error validasi, pindahkan fokus ke field pertama yang salah.
- Saat bottom sheet terbuka, fokus masuk ke sheet dan kembali ke pemicu saat
  ditutup.
- Jangan membuat fokus terjebak di elemen yang tidak terlihat.

### 4.3 State

- Tombol toggle (like, suara) memakai `Semantics(toggled: ...)`.
- Tab aktif memakai `Semantics(selected: true)`.
- Loading memakai label "Memuat" dan tidak dibacakan berulang.
- Elemen disabled tetap punya label dan alasan bila perlu.

---

## 5. Motor Accessibility

- Semua aksi punya alternatif ketuk; jangan hanya swipe, long-press, atau drag.
- Carousel foto: sediakan tombol sebelumnya/berikutnya.
- Peta: sediakan daftar tempat dan tombol "Buka detail".
- Pin lokasi di form: sediakan tombol "Gunakan lokasi saya" dan input koordinat
  manual sebagai alternatif drag.
- Slider rating: sediakan tombol bintang yang bisa diketuk, bukan hanya slider.
- Jangan memakai gesture dua jari sebagai satu-satunya cara.
- Dukung keyboard eksternal dan switch access:
  - `FocusableActionDetector` untuk aksi kustom.
  - `Shortcuts`/`Actions` untuk enter/escape.
- Jangan memaksa pengguna menahan tombol.

---

## 6. Form

- Label selalu terlihat; placeholder bukan pengganti label.
- `TextInputAction.next` dan `keyboardType` sesuai.
- Error di bawah field + ikon + teks; hubungkan dengan `Semantics`/
  `errorText`.
- Jangan menghapus isian saat validasi gagal.
- Counter karakter diumumkan secukupnya (jangan setiap ketikan).
- Tombol submit punya state loading dan tidak bisa ditekan ganda.
- Untuk rating, gunakan grup dengan label "Rating pemosting" dan setiap bintang
  punya label "1 dari 5".

---

## 7. Peta & Navigasi

Peta tidak boleh menjadi satu-satunya sumber informasi.

Wajib ada:

- [ ] Ringkasan teks lokasi: nama, alamat (jika ada), koordinat.
- [ ] Daftar langkah arah dalam teks.
- [ ] Jarak dan estimasi waktu dalam teks.
- [ ] Status GPS: mencari, aktif, ditolak, gagal.
- [ ] Tombol coba lagi saat gagal.
- [ ] Label semantik pada marker.
- [ ] Tombol "Daftar tempat" yang membuka daftar pin di viewport.
- [ ] Popup card bisa dibaca dan ditutup dengan tombol.
- [ ] Atribusi OSM yang terbaca.
- [ ] Legenda rute dengan teks, bukan hanya warna.

Aturan:

- Saat langkah rute berubah, umumkan langkah baru (jangan spam).
- Panduan suara default mati; pengguna mengaktifkannya.
- Saat pengguna menggeser peta, sediakan tombol "Ikuti lokasi".
- Jangan memakai `role="application"`/`Semantics` yang mengunci screen reader
  pada peta.

---

## 8. Media

- Setiap foto punya alt text. Jika pengguna tidak mengisi, gunakan default netral.
- Foto dekoratif tidak dibacakan.
- Jangan memakai gambar sebagai satu-satunya cara menyampaikan fasilitas.
- Ikon fasilitas selalu disertai label teks di detail.
- Video (jika ada nanti) wajib punya caption.

---

## 9. Navigasi Aplikasi

- Judul layar diumumkan saat pindah halaman.
- Tombol kembali selalu ada di layar non-tab.
- Deep link yang gagal menampilkan layar "Tidak ditemukan" dengan tombol ke
  Beranda, bukan layar kosong.
- Dock punya label dan state aktif.
- Jangan mengubah urutan tab antar rilis.

---

## 10. Checklist per Layar

Gunakan checklist ini di PR:

### Umum

- [ ] Semua target sentuh ≥ 48×48 dp.
- [ ] Semua ikon aksi punya label.
- [ ] Kontras teks & UI lolos.
- [ ] Text scale 200% tidak memotong konten penting.
- [ ] Reduce motion dihormati.
- [ ] Tidak ada informasi yang hanya warna.
- [ ] Ada state loading, empty, error.

### Beranda & Cari

- [ ] Kartu dibacakan sebagai satu grup yang bermakna.
- [ ] Like punya state dan label jumlah.
- [ ] Ikon lonceng punya label "Notifikasi" dan target 48 dp.
- [ ] Hasil pencarian diumumkan.
- [ ] Ketuk kartu kategori langsung membuka hasil tanpa gesture rumit.
- [ ] Filter bisa dioperasikan tanpa gesture rumit.
- [ ] Empty state membedakan "belum ada" dan "tidak cocok".

### Detail & Galeri

- [ ] Rating dibacakan "x dari 5".
- [ ] Badge tidak hanya warna.
- [ ] Galeri bisa dioper dengan tombol.
- [ ] Peta punya alternatif teks.
- [ ] Tombol navigasi selalu terlihat.

### Tambah Postingan

- [ ] Setiap field punya label dan error inline.
- [ ] Rating bisa dipilih tanpa slider.
- [ ] Foto bisa dihapus dan diatur sampul tanpa drag.
- [ ] Peta lokasi punya alternatif tombol.
- [ ] Draft tidak hilang saat pindah langkah.
- [ ] Konfirmasi sebelum membuang draft.

### Peta

- [ ] Pin punya label, dan ada tombol "Daftar tempat".
- [ ] Popup memakai semantik kartu yang sama dengan timeline.
- [ ] Popup card terbaca sebagai satu grup dan bisa ditutup dengan tombol.
- [ ] Popup tidak menutupi dock atau tombol "Lokasi saya".
- [ ] Peta tidak menjadi satu-satunya sumber informasi.

### Navigasi

- [ ] Langkah aktif diumumkan.
- [ ] Panel langkah bisa dibaca tanpa peta.
- [ ] Status GPS jelas.
- [ ] Tombol suara punya state on/off.
- [ ] Rute gagal tidak menggambar garis karangan.

---

## 11. Pengujian

### 11.1 Perangkat & alat

| Alat | Yang diuji |
|---|---|
| TalkBack (Android) | Urutan fokus, label, aksi |
| VoiceOver (iOS) | Sama |
| Text scale 200% | Layout, truncation |
| Switch Access / keyboard | Semua aksi bisa dijangkau |
| Kontras (Stark/axe) | Warna |
| Reduce motion | Animasi |
| Jaringan lambat/offline | State |

### 11.2 Skenario wajib

1. Aktifkan TalkBack, buka Beranda, dengarkan satu kartu. Pastikan tidak ada
   elemen tanpa label.
2. Buka detail, pastikan rating dan fasilitas terbaca.
3. Buka navigasi dengan GPS mati; pastikan pesan dan tombol coba lagi terbaca.
4. Buat postingan hanya dengan keyboard/switch.
5. Perbesar teks 200%, pastikan tombol tidak terpotong.
6. Aktifkan reduce motion, pastikan tidak ada animasi panjang.
7. Buka Peta dengan TalkBack, buka "Daftar tempat", pilih satu tempat, lalu
   tutup popup dengan tombol.
7. Tolak izin lokasi permanen, pastikan ada jalan ke pengaturan.

---

## 12. Keterbatasan yang Diketahui

| Hal | Status |
|---|---|
| Peta belum punya mode kontras tinggi khusus | Ditunda |
| Belum ada audit screen reader menyeluruh | Wajib sebelum rilis |
| Belum ada dukungan bahasa isyarat/video | Di luar MVP |
| Kontras dan keterbacaan dark mode | Mode tersedia; perlu audit menyeluruh |
| Offline penuh | Ditunda |
| Panduan suara Indonesia/Inggris | Perlu uji pelafalan dan ketersediaan suara perangkat |

---

## 13. Definition of Done Aksesibilitas

- [ ] Checklist §10 untuk layar terkait tercentang.
- [ ] Diuji dengan TalkBack **dan** VoiceOver.
- [ ] Diuji text scale 200%.
- [ ] Diuji tanpa gesture (switch/keyboard).
- [ ] Tidak ada temuan kritis dari audit internal.
- [ ] Temuan yang ditunda dicatat di §12 dengan alasan.
