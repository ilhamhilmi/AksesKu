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
`sand100/400/900`, `success`, `warning`, `danger`, `info`.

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
- Halaman masih canvas kosong. Tambahkan layar baru di `lib/features/<nama>/`
  lalu pasang widget-nya sebagai body di `lib/features/shell/dock_shell.dart`.
- Palet ini light-only. Kalau nanti butuh dark mode, tambahkan
  `AppTheme.dark` dengan `ColorScheme.dark` dan token yang sama.
