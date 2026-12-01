import 'package:material_ui/material_ui.dart';

import '../core/data/place_repository.dart';
import '../l10n/l10n.dart';

Future<bool> confirmAndDeleteComment(
  BuildContext context,
  PlaceRepository repository,
  String commentId,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.strings.deleteCommentTitle),
      content: Text(context.strings.deleteCommentBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.strings.delete),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  try {
    await repository.deleteComment(commentId);
    return true;
  } on AuthRequiredException {
    if (context.mounted) _showError(context, context.strings.sessionExpired);
  } on PlaceDataException {
    if (context.mounted) {
      _showError(context, context.strings.deleteCommentFailed);
    }
  }
  return false;
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
