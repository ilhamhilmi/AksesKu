# Design System — Rangkul Mobile

Token diambil dari design system web [Rangkul](https://rangkuldisabilitas.vercel.app/)
(CSS `:root` + `@theme`). Semua nilai ada di `lib/design_system/`.

## Font

| Token | Family | Dipakai untuk |
|---|---|---|
| `AppFonts.sans` | Lexend | body, heading, tombol (default app) |
| `AppFonts.display` | Plus Jakarta Sans | wordmark / brand |
| `AppFonts.mono` | JetBrains Mono | angka, koordinat, kode |

File: `assets/fonts/*.ttf` (variable font, weight 100–900), didaftarkan di `pubspec.yaml`.

Skala teks ada di `AppTypography.textTheme` (Material `TextTheme`):
`displayLarge 60`, `displayMedium 48`, `displaySmall 36`, `headlineLarge 30`,
`headlineMedium 24`, `headlineSmall 20`, `titleLarge 18`, `titleMedium 16`,
`titleSmall 14`, `bodyLarge 18`, `bodyMedium 16`, `bodySmall 14`,
`labelLarge 16`, `labelMedium 14`, `labelSmall 12`.

Style tambahan: `AppTypography.brand`, `AppTypography.eyebrow`, `AppTypography.mono`.

## Warna

Semantik (pakai ini di layar):

| Token | Hex | Fungsi |
|---|---|---|
| `canvas` | `#FAF8F4` | background layar |
| `surface` | `#FFFFFF` | card, input, sheet |
| `surfaceMuted` | `#F4F1EA` | section/panel sekunder |
| `surfaceInverse` | `#093E39` | panel gelap |
| `ink` | `#1C1917` | teks utama |
| `inkMuted` | `#57534E` | teks sekunder |
| `inkInverse` | `#FAF8F4` | teks di atas gelap |
| `line` | `#E5DFD3` | border |
| `lineStrong` | `#78716C` | border tegas |
| `focus` | `#0B5F56` | outline fokus |
| `primary600` | `#0F7B6F` | tombol/link utama |
| `primary700` | `#0B5F56` | hover/tekan |
| `secondary400` | `#F5B942` | aksen amber |

Skala lengkap: `primary50–950` (teal), `secondary50–950` (amber),
`sand100/400/900`, `success`, `warning`, `danger`, `info`, plus `violet50/700`
dan `pink50/700` untuk identitas kategori tempat.

## Spacing, radius, shadow, motion

- `AppSpacing`: `xxs 2`, `xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 20`, `xxl 24`,
  `xxxl 32`, `section 48`, `hero 64`, `page 20` (padding kiri-kanan mobile).
- `AppRadius`: `input 10`, `button 12`, `card 16`, `sheet 24`.
- `AppShadows`: `xs`, `card`, `lifted` (tipis, warna ink 6–10%).
- `AppMotion`: `easeSoft` (`cubic-bezier(.22, 1, .36, 1)`), `fast 150ms`,
  `base 200ms`, `slow 300ms`.

## Cara pakai

```dart
// Warna
Container(color: AppColors.surfaceMuted)

// Teks dari theme (ikut warna & font global)
Text('Jelajahi tempat', style: Theme.of(context).textTheme.headlineMedium)

// Teks sekunder
Text(
  'Deskripsi',
  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
    color: AppColors.inkMuted,
  ),
)

// Jarak & radius
Padding(
  padding: const EdgeInsets.all(AppSpacing.lg),
  child: DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.line),
    ),
  ),
)
```

`FilledButton`, `OutlinedButton`, `Card`, `TextField`, `Chip`, dan `AppBar`
sudah otomatis mengikuti token lewat `AppTheme.light` di `lib/main.dart`.
Jadi jangan hardcode warna/ukuran kalau ada token-nya.

## Catatan

- Dock tetap bergaya kaca gelap, tapi warnanya sekarang dari token:
  `surfaceInverse` (teal gelap) untuk permukaan, `inkInverse` untuk pill dan
  ikon, `primary900` untuk ikon aktif, dan `primary800` untuk tombol plus.
  Dock sengaja tidak ikut terang supaya tetap terbaca di atas canvas krem.
- Warna kartu kategori diambil dari `PlaceCategory.strongColor` dengan gradient
  tipis (lebih terang → base → lebih gelap); label memakai `inkInverse` dan
  ikon menjadi watermark gelap semi-transparan di kanan bawah kartu.
- Beranda dan Cari sudah punya UI awal, begitu juga Detail Tempat. Peta dan
  Profil masih canvas kosong. Tambahkan layar baru di `lib/features/<nama>/`
  lalu pasang widget-nya sebagai body di `lib/features/shell/dock_shell.dart`
  (sementara; target akhir memakai `go_router`).
- Badge fasilitas dipakai bersama oleh kartu timeline dan halaman detail lewat
  `lib/widgets/facility_badge.dart`. Baris pemosting memakai
  `lib/widgets/poster_row.dart` dengan avatar inisial.
- Palet ini light-only. Kalau nanti butuh dark mode, tambahkan
  `AppTheme.dark` dengan `ColorScheme.dark` dan token yang sama.
- Status implementasi: token, theme, font, dock, UI Cari, Beranda, dan Detail
  sudah ada; layar fitur lain belum. Urutan pengerjaan ada di
  [`roadmap.md`](./roadmap.md).
- Aturan aksesibilitas visual & interaksi ada di
  [`accessibility.md`](./accessibility.md).

## Komponen & Pola Mobile

Token di atas dipakai lewat theme. Bagian ini mengatur bagaimana komponen
disusun agar layar terasa satu produk, bukan kumpulan widget default.

### App bar

- Latar `canvas`, tanpa shadow, judul `titleLarge`/`headlineSmall`.
- Tombol kembali 48×48 dp, label semantik "Kembali".
- Maksimal dua aksi di kanan; aksi lain masuk menu bawah.
- **Beranda** adalah pengecualian: wordmark "Rangkul" di tengah dan ikon
  lonceng Notifikasi di kanan. Layar lain memakai judul rata kiri.
- Ikon lonceng target sentuh 48×48 dp, label semantik "Notifikasi".

### Kartu

- `AppColors.surface`, border `line`, radius `AppRadius.card`, shadow `card`.
- Padding isi `AppSpacing.lg` (16).
- Foto sampul rasio 16:9, `ClipRRect` radius atas mengikuti kartu.
- Satu kartu = satu topik. Jangan menaruh dua aksi utama yang bersaing.
- Kartu yang bisa diketuk memakai `InkWell` dengan radius yang sama.

### Kartu Beranda

- Susunan: foto 16:9 → chip kategori → nama tempat → ringkasan 2 baris →
  baris aksi.
- Baris aksi: like (ikon jempol + jumlah) di kiri, **Lihat Detail** dan
  **Navigasi** di kanan.
- **Navigasi** adalah aksi utama (satu-satunya `FilledButton` di kartu);
  **Lihat Detail** memakai `OutlinedButton`/`TextButton`.
- Like tidak memakai warna saja: ikon terisi + jumlah + `Semantics(toggled:)`.
- Jangan menambah elemen lain sampai keputusan Beranda final (lihat
  [`screens.md`](./screens.md) §7).

### Kartu kategori (Cari)

- Grid 2 kolom, rasio seragam, tinggi minimum 96 dp.
- Isi: ikon kategori + nama kategori, latar warna `PlaceCategory` (lihat
  catatan token di atas).
- State terpilih: border tebal + ikon centang + teks, bukan hanya perubahan
  warna.
- Seluruh kartu adalah satu target sentuh ≥ 48 dp.

### Popup card Peta

- Kartu mengambang di atas peta dan di atas dock; jangan menutupi dock atau
  tombol "Lokasi saya".
- Memakai **komponen kartu yang sama dengan timeline** (`PlaceCard`), bukan
  varian gaya baru.
- Isi: foto sampul, kategori, nama tempat, ringkasan, like (ikon jempol +
  jumlah), **Lihat Detail**, **Navigasi**, dan tombol tutup berlabel "Tutup".
- Muncul tanpa transisi halaman (bukan route baru); animasi slide/fade pendek
  yang menghormati reduce motion.
- Ketuk area peta kosong menutup popup; tombol tutup tetap wajib ada.

### Tombol

- Aksi utama: `FilledButton` (tinggi 56, radius 12).
- Aksi sekunder: `OutlinedButton` (border `line`, latar `surface`).
- Aksi teks: `TextButton` (warna `primary700`).
- Aksi destruktif: `FilledButton` warna `danger600`, bukan teks merah di atas
  putih.
- Satu layar hanya punya satu tombol utama yang menonjol.
- Ikon di tombol selalu disertai teks, kecuali ikon yang sudah universal
  (kembali, tutup) dan tetap punya label semantik.

### Chip

- Kategori & fasilitas memakai `Chip`/`FilterChip` dengan label teks.
- Chip aktif memakai `primary100` + teks `primary900` + border `primary600`;
  jangan hanya mengubah warna teks.
- Fasilitas memakai ikon + teks; ikon tidak menggantikan label.

### Rating

- Tampilkan bintang **dan** teks "4 dari 5".
- Untuk input, gunakan lima tombol bintang berukuran ≥ 48 dp, bukan slider.
- Badge "Ramah Disabilitas" memakai `success50` + ikon + teks; jangan hanya
  warna hijau.

### Input & form

- Label selalu terlihat di atas field; placeholder hanya contoh.
- Border input memakai `lineStrong` saat tidak fokus agar kontras ≥ 3:1.
- Error: border `danger600`, teks + ikon di bawah field.
- Counter karakter memakai `labelSmall` dan tidak berkedip.
- Jarak antar field `AppSpacing.lg`; antar bagian `AppSpacing.xxl`.

### Bottom sheet

- Radius atas `AppRadius.sheet` (24), latar `surface`.
- Ada handle, judul, dan tombol tutup.
- Tinggi mengikuti konten; jika panjang, bisa di-scroll.
- Saat terbuka, fokus masuk ke sheet; saat ditutup, kembali ke pemicu.

### State

- **Loading:** skeleton dengan bentuk mirip konten, bukan spinner penuh layar.
- **Empty:** ikon/ilustrasi ringan + judul + penjelasan + satu CTA.
- **Error:** pesan spesifik + tombol "Coba lagi"; jangan menampilkan kode error.
- **Offline:** banner tipis di atas konten + data cache bila ada.

### Motion

- Gunakan `AppMotion.fast` untuk feedback ketuk, `base` untuk elemen masuk,
  `slow` untuk sheet.
- Hormati `MediaQuery.disableAnimationsOf(context)`.
- Jangan memakai animasi dekoratif yang tidak punya fungsi.

### Jangan

- Jangan hardcode hex, radius, atau spacing jika ada token.
- Jangan memakai gradient ramai, glassmorphism berlebihan, atau shadow tebal.
- Jangan memakai warna sebagai satu-satunya penanda status.
- Jangan memakai font di bawah 12 sp.
- Jangan membuat komponen baru di `design_system/`; taruh widget bersama di
  `lib/shared/widgets/`.
