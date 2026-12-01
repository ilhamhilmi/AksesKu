import 'package:material_ui/material_ui.dart';

import '../design_system/app_colors.dart';

/// Fasilitas disabilitas.
///
/// Dipakai untuk badge di kartu timeline dan kartu kategori fasilitas di Cari.
/// Hanya fasilitas yang tercatat yang ditampilkan; yang tidak tercatat berarti
/// belum diverifikasi, bukan berarti tidak tersedia.
enum Facility {
  ramp(
    'Ramp landai',
    Icons.ramp_right_rounded,
    AppColors.info50,
    AppColors.info700,
  ),
  lift(
    'Lift aksesibel',
    Icons.elevator_rounded,
    AppColors.violet50,
    AppColors.violet700,
  ),
  accessibleToilet(
    'Toilet aksesibel',
    Icons.accessible_rounded,
    AppColors.primary50,
    AppColors.primary700,
  ),
  guidingBlock(
    'Guiding block',
    Icons.texture_rounded,
    AppColors.secondary100,
    AppColors.secondary700,
  ),
  accessibleParking(
    'Parkir aksesibel',
    Icons.local_parking_rounded,
    AppColors.pink50,
    AppColors.pink700,
  );

  const Facility(this.label, this.icon, this.softColor, this.strongColor);

  final String label;
  final IconData icon;
  final Color softColor;
  final Color strongColor;
}
