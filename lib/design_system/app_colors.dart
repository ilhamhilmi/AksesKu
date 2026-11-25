import 'package:flutter/painting.dart';

/// Palet warna Rangkul.
///
/// Skala 50-950 sengaja dinamai sama seperti design token web (Tailwind),
/// jadi kalau nanti nyontek warna dari web tinggal pakai nomor yang sama.
abstract final class AppColors {
  // Primary — biru. Dipakai untuk tombol, tautan, dan penanda aktif.
  static const primary50 = Color(0xFFEEF4FE);
  static const primary100 = Color(0xFFDCE8FC);
  static const primary200 = Color(0xFFBCD2F8);
  static const primary300 = Color(0xFF8DB1F2);
  static const primary600 = Color(0xFF0B439F);
  static const primary700 = Color(0xFF093786);
  static const primary800 = Color(0xFF082C6B);
  static const primary900 = Color(0xFF062453);
  static const primary950 = Color(0xFF03142F);

  /// Aksen wordmark "Ku" di header.
  static const brandAccent = Color(0xFFF8B24A);

  // Amber untuk aksen kategori dan badge, bukan warna latar tema.
  static const secondary50 = Color(0xFFFFF8EB);
  static const secondary100 = Color(0xFFFEEDC7);
  static const secondary200 = Color(0xFFFCD98A);
  static const secondary300 = Color(0xFFF9C04D);
  static const secondary400 = Color(0xFFF5B942);
  static const secondary500 = Color(0xFFE08A00);
  static const secondary600 = Color(0xFFB45309);
  static const secondary700 = Color(0xFF92400E);
  static const secondary800 = Color(0xFF78350F);
  static const secondary950 = Color(0xFF3B1A07);

  // Sand — netral hangat untuk peta dan ornamen.
  static const sand100 = Color(0xFFF4F1EA);
  static const sand400 = Color(0xFFA8A093);
  static const sand900 = Color(0xFF1C1917);

  // Status.
  static const success50 = Color(0xFFDCFCE7);
  static const success600 = Color(0xFF15803D);
  static const success700 = Color(0xFF166534);

  static const warning50 = Color(0xFFFEF3C7);
  static const warning600 = Color(0xFFB45309);
  static const warning700 = Color(0xFF92400E);

  static const danger50 = Color(0xFFFEE2E2);
  static const danger600 = Color(0xFFB91C1C);
  static const danger700 = Color(0xFF991B1B);

  static const info50 = Color(0xFFE0F2FE);
  static const info600 = Color(0xFF0369A1);
  static const info700 = Color(0xFF075985);

  // Aksen tambahan untuk identitas kategori.
  static const violet50 = Color(0xFFF5F3FF);
  static const violet700 = Color(0xFF6D28D9);
  static const pink50 = Color(0xFFFDF2F8);
  static const pink700 = Color(0xFFBE185D);

  // Semantic — pakai ini di layar, bukan skala di atas, biar konsisten.
  static const canvas = surface;
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF4F1EA);
  static const surfaceInverse = Color(0xFF062453);

  static const ink = Color(0xFF1C1917);
  static const inkMuted = Color(0xFF57534E);
  static const inkInverse = Color(0xFFFAF8F4);

  static const line = Color(0xFFE5DFD3);
  static const lineStrong = Color(0xFF78716C);
  static const focus = Color(0xFF093786);
  static const overlay = Color(0x8C1C1917);
  static const white = Color(0xFFFFFFFF);

  // Warna bayangan (ink dengan alpha 6%, 8%, 10%).
  static const shadowXs = Color(0x0F1C1917);
  static const shadowCard = Color(0x141C1917);
  static const shadowLifted = Color(0x1A1C1917);
}
