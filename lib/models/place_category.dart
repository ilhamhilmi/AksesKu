import 'package:material_ui/material_ui.dart';

import '../design_system/app_colors.dart';

/// Kategori tempat.
///
/// Dipakai di Search sekarang, nanti juga di Create dan Home.
/// `strongColor` jadi dasar gradient kartu dan warna ikon.
enum PlaceCategory {
  wisata('Wisata', Icons.landscape_rounded, AppColors.success700),
  kuliner('Kuliner', Icons.restaurant_rounded, AppColors.secondary700),
  transportasi(
    'Transportasi',
    Icons.directions_bus_filled_rounded,
    AppColors.info700,
  ),
  ibadah('Ibadah', Icons.self_improvement_rounded, AppColors.violet700),
  fasilitasUmum(
    'Fasilitas Umum',
    Icons.location_city_rounded,
    AppColors.primary700,
  ),
  fasilitasKesehatan(
    'Fasilitas Kesehatan',
    Icons.local_hospital_rounded,
    AppColors.danger700,
  ),
  pusatPerbelanjaan(
    'Pusat Perbelanjaan',
    Icons.shopping_bag_rounded,
    AppColors.pink700,
  ),
  lainnya('Lainnya', Icons.more_horiz_rounded, AppColors.inkMuted);

  const PlaceCategory(this.label, this.icon, this.strongColor);

  final String label;
  final IconData icon;
  final Color strongColor;
}
