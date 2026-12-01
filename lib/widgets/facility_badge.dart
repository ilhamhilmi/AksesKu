import 'package:material_ui/material_ui.dart';

import '../design_system/app_tokens.dart';
import '../models/facility.dart';

/// Badge fasilitas dengan ikon + label. Dipakai di kartu timeline dan detail.
class FacilityBadge extends StatelessWidget {
  const FacilityBadge({super.key, required this.facility});

  final Facility facility;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: facility.softColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: facility.strongColor.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(facility.icon, size: 16, color: facility.strongColor),
          const SizedBox(width: AppSpacing.xs),
          Text(
            facility.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: facility.strongColor,
              fontSize: 12,
              height: 1.2,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
