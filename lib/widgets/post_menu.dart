import 'package:material_ui/material_ui.dart';

import '../core/data/place_repository.dart';
import '../design_system/app_tokens.dart';
import '../models/post.dart';
import 'report_sheet.dart';
import '../l10n/l10n.dart';

/// Panel aksi kartu postingan: pemilik bisa menghapus, pengguna lain melapor.
Future<void> showPostMenu(
  BuildContext context, {
  required Post post,
  required PlaceRepository? repository,
  required VoidCallback onDeleted,
}) async {
  final isOwner = repository?.currentUser?.id == post.posterId;

  final action = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.md),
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
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            leading: Icon(
              isOwner ? Icons.delete_outline_rounded : Icons.flag_outlined,
              color: isOwner ? Theme.of(context).colorScheme.error : null,
            ),
            title: Text(
              isOwner ? context.strings.deletePost : context.strings.report,
              style: isOwner
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
            onTap: () =>
                Navigator.of(context).pop(isOwner ? 'delete' : 'report'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;

  if (action == 'report') {
    final reported = await showReportSheet(context, post.placeName);
    if (!reported || !context.mounted) return;
    _message(context, context.strings.reportSent);
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.strings.deletePostTitle),
      content: Text(context.strings.deletePostBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: Text(context.strings.delete),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final repo = repository;
  if (repo == null) return;

  try {
    await repo.deletePost(post.id);
    if (!context.mounted) return;
    onDeleted();
    _message(context, context.strings.postDeleted);
  } on AuthRequiredException {
    if (context.mounted) {
      _message(context, context.strings.sessionExpired);
    }
  } on PlaceDataException catch (error) {
    if (context.mounted) _message(context, error.message);
  }
}

void _message(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
