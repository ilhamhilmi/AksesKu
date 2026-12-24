import 'package:material_ui/material_ui.dart';

import '../core/data/place_repository.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import '../l10n/l10n.dart';
import '../models/post.dart';

Future<void> showReportSheet(
  BuildContext context,
  Post post,
  PlaceRepository? repository,
) async {
  if (repository == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.strings.databaseNotConfigured)),
    );
    return;
  }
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
    builder: (context) => _ReportSheet(post: post, repository: repository),
  );
  if (reported == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.strings.reportSent)));
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.post, required this.repository});

  final Post post;
  final PlaceRepository repository;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _selected = <String>{};
  final _noteController = TextEditingController();
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.reportPost(
        widget.post.id,
        reasons: _selected.toList(),
        note: _noteController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AuthRequiredException {
      if (mounted) setState(() => _error = context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (mounted) {
        setState(() => _error = context.localizeMessage(error.message));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    final reasons = {
      'incorrect_information': strings.incorrectInformation,
      'inappropriate_content': strings.inappropriateContent,
      'spam': strings.spam,
      'not_accessibility_related': strings.notAccessibilityRelated,
      'other': strings.other,
    };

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
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  tooltip: context.strings.close,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              widget.post.placeName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final reason in reasons.entries)
              CheckboxListTile(
                value: _selected.contains(reason.key),
                onChanged: _submitting
                    ? null
                    : (checked) {
                        setState(() {
                          if (checked ?? false) {
                            _selected.add(reason.key);
                          } else {
                            _selected.remove(reason.key);
                          }
                        });
                      },
                title: Text(reason.value, style: theme.textTheme.bodyMedium),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary600,
              ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _noteController,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 3,
              maxLength: 300,
              decoration: InputDecoration(
                labelText: context.strings.reportNotes,
                alignLabelWithHint: true,
              ),
            ),
            if (_error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selected.isEmpty || _submitting ? null : _submit,
                child: Text(
                  _submitting ? strings.sendingReport : strings.sendReport,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
