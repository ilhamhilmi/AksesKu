import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../core/config/browse_location.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import 'area_picker.dart';

/// Pilihan area jelajah, dipakai di onboarding dan pengaturan.
class BrowseLocationOptions extends StatelessWidget {
  const BrowseLocationOptions({
    super.key,
    required this.preferences,
    this.closeAfterAreaPick = false,
  });

  final AppPreferences preferences;

  /// Tutup sheet pemanggil setelah wilayah dipilih.
  final bool closeAfterAreaPick;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final location = preferences.browseLocation;
    final colors = Theme.of(context).colorScheme;
    final nearby = location.scope == BrowseLocationScope.nearby;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (scope, icon, label, details, onTap) in [
          (
            BrowseLocationScope.nearby,
            Icons.my_location_rounded,
            strings.onboardingNearby,
            strings.onboardingNearbyHint,
            () => preferences.setBrowseLocation(
              BrowseLocation.nearby(
                location.radiusKm ?? BrowseLocation.defaultRadius,
              ),
            ),
          ),
          (
            BrowseLocationScope.area,
            Icons.location_city_rounded,
            strings.onboardingChooseArea,
            location.areaName,
            () async {
              final area = await pickBrowseArea(context);
              if (!context.mounted || area == null) return;
              await preferences.setBrowseLocation(area);
              if (closeAfterAreaPick && context.mounted) {
                Navigator.of(context).maybePop();
              }
            },
          ),
          (
            BrowseLocationScope.everywhere,
            Icons.public_rounded,
            strings.onboardingEverywhere,
            null,
            () => preferences.setBrowseLocation(
              const BrowseLocation.everywhere(),
            ),
          ),
        ]) ...[
          Material(
            color: scope == location.scope
                ? colors.primaryContainer
                : colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.input),
              side: BorderSide(
                color: scope == location.scope
                    ? colors.primary
                    : colors.outlineVariant,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(icon),
              title: Text(label),
              subtitle: details == null ? null : Text(details),
              selected: scope == location.scope,
              trailing: Icon(
                scope == BrowseLocationScope.area
                    ? Icons.chevron_right_rounded
                    : scope == location.scope
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
              ),
              onTap: onTap,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (scope == BrowseLocationScope.nearby && nearby)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final km in BrowseLocation.radiusOptions)
                    ChoiceChip(
                      label: Text('$km km'),
                      selected: km == location.radiusKm,
                      selectedColor: colors.primary,
                      checkmarkColor: colors.onPrimary,
                      labelStyle: TextStyle(
                        color: km == location.radiusKm
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                      ),
                      side: BorderSide(
                        color: km == location.radiusKm
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                      onSelected: (_) => preferences.setBrowseLocation(
                        BrowseLocation.nearby(km),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
