import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import 'browse_location_options.dart';

Future<void> showBrowseLocationSheet(
  BuildContext context,
  AppPreferences preferences,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.strings.browseLocation,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            BrowseLocationOptions(
              preferences: preferences,
              closeAfterAreaPick: true,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Empty state dengan ajakan membuka pengaturan area jelajah.
class BrowseLocationEmptyState extends StatelessWidget {
  const BrowseLocationEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.location_off_rounded,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 44,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(message, textAlign: TextAlign.center),
        if (preferences != null) ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const ValueKey('browse-location-cta'),
            onPressed: () => showBrowseLocationSheet(context, preferences),
            icon: const Icon(Icons.location_on_outlined),
            label: Text(context.strings.changeBrowseLocation),
          ),
        ],
      ],
    );
  }
}
