import 'package:flutter/material.dart';

import '../core/data/place_repository.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import '../models/post.dart';
import 'report_sheet.dart';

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
    backgroundColor: AppColors.surface,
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
                color: AppColors.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            leading: Icon(
              isOwner ? Icons.delete_outline_rounded : Icons.flag_outlined,
              color: isOwner ? AppColors.danger700 : null,
            ),
            title: Text(
              isOwner ? 'Hapus postingan' : 'Laporkan',
              style: isOwner
                  ? const TextStyle(color: AppColors.danger700)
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
    _message(context, 'Laporan terkirim. Terima kasih.');
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus postingan ini?'),
      content: const Text('Postingan dan fotonya akan dihapus permanen.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger700),
          child: const Text('Hapus'),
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
    _message(context, 'Postingan dihapus.');
  } on AuthRequiredException {
    if (context.mounted) {
      _message(context, 'Sesi berakhir. Silakan masuk lagi.');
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
