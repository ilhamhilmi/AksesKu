import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Keluarga font yang dipakai aplikasi.
///
/// File-nya ada di `assets/fonts/`, satu file per weight.
abstract final class AppFonts {
  /// Body, heading, dan wordmark: SF Pro Text (optical size untuk UI).
  static const sans = 'SFPro';

  /// Wordmark/brand. Sama dengan [sans], disimpan terpisah agar mudah diganti.
  static const display = 'SFPro';

  /// Angka, koordinat, kode.
  static const mono = 'JetBrainsMono';
}

abstract final class AppTypography {
  /// Skala tipografi. Ukuran & line-height mengikuti token web.
  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 60,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.5,
      color: AppColors.ink,
    ),
    displayMedium: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 48,
      height: 1.1667,
      fontWeight: FontWeight.w700,
      letterSpacing: -1,
      color: AppColors.ink,
    ),
    displaySmall: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 36,
      height: 1.2222,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.7,
      color: AppColors.ink,
    ),
    headlineLarge: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 30,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      color: AppColors.ink,
    ),
    headlineMedium: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 24,
      height: 1.3333,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      color: AppColors.ink,
    ),
    headlineSmall: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 20,
      height: 1.4,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.25,
      color: AppColors.ink,
    ),
    titleLarge: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 18,
      height: 1.5556,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    titleSmall: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 14,
      height: 1.4286,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 18,
      height: 1.5556,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 16,
      height: 1.625,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
    ),
    bodySmall: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 14,
      height: 1.625,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
    ),
    labelLarge: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w500,
      color: AppColors.ink,
    ),
    labelMedium: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 14,
      height: 1.4286,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    labelSmall: TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: 12,
      height: 1.3333,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.7,
      color: AppColors.inkMuted,
    ),
  );

  /// Wordmark "Rangkul" dan judul besar bergaya brand.
  static const brand = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.ink,
  );

  /// Label kecil huruf kapital di atas judul section, mis. "INFORMASI & NAVIGASI".
  static const eyebrow = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 12,
    height: 1.3333,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.92,
    color: AppColors.inkMuted,
  );

  /// Angka, jarak, koordinat, kode.
  static const mono = TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );
}
