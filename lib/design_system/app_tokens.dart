import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Jarak. Skala 4px, sama seperti `--spacing` di web.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double section = 48;
  static const double hero = 64;

  /// Padding kiri-kanan default layar mobile.
  static const double page = 20;
}

/// Sudut membulat.
abstract final class AppRadius {
  static const double input = 10;
  static const double button = 12;
  static const double card = 16;
  static const double sheet = 24;
  static const double pill = 999;
}

/// Bayangan. Sengaja tipis dan hangat, bukan hitam pekat.
abstract final class AppShadows {
  static const List<BoxShadow> xs = [
    BoxShadow(color: AppColors.shadowXs, blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadowCard, blurRadius: 8, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> lifted = [
    BoxShadow(
      color: AppColors.shadowLifted,
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Durasi & kurva animasi. `easeSoft` = cubic-bezier(.22, 1, .36, 1).
abstract final class AppMotion {
  static const Cubic easeSoft = Cubic(0.22, 1, 0.36, 1);

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
}
