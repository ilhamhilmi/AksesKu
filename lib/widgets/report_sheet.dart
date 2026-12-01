import 'package:material_ui/material_ui.dart';

import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import '../l10n/l10n.dart';

/// Panel laporan postingan. `true` bila pengguna mengirim laporan.
Future<bool> showReportSheet(BuildContext context, String placeName) async {
  final reported = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: (context) => _ReportSheet(placeName: placeName),
  );
  return reported ?? false;
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.placeName});

  final String placeName;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _selected = <int>{};
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final reasons = [
      strings.incorrectInformation,
      strings.inappropriateContent,
      strings.spam,
      strings.notAccessibilityRelated,
      strings.other,
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.strings.reportPost,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  tooltip: context.strings.close,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              widget.placeName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final (index, reason) in reasons.indexed)
              CheckboxListTile(
                value: _selected.contains(index),
                onChanged: (checked) {
                  setState(() {
                    if (checked ?? false) {
                      _selected.add(index);
                    } else {
                      _selected.remove(index);
                    }
                  });
                },
                title: Text(reason, style: theme.textTheme.bodyMedium),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary600,
              ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 3,
              maxLength: 300,
              decoration: InputDecoration(
                labelText: context.strings.reportNotes,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.of(context).pop(true),
                child: Text(context.strings.sendReport),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
