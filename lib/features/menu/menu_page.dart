import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/level_badge.dart';
import '../notifications/notifications_page.dart';
import 'badge_guide_page.dart';

/// Menu hamburger dari halaman profil.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key, this.repository, this.totalLikes});

  final PlaceRepository? repository;
  final int? totalLikes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = repository?.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xxxl,
        ),
        children: [
          if (user != null) ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary100,
                  foregroundImage: user.avatarUrl?.isNotEmpty == true
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: Text(
                    user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: theme.textTheme.titleSmall),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '@${user.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                          LevelBadge(totalLikes: totalLikes ?? 0, size: 16),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(height: 1, color: AppColors.line),
          ],
          _item(
            context,
            icon: Icons.settings_outlined,
            label: 'Pengaturan',
            onTap: () => _soon(context, 'Pengaturan'),
          ),
          _item(
            context,
            icon: Icons.notifications_outlined,
            label: 'Notifikasi',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotificationsPage(repository: repository),
              ),
            ),
          ),
          _item(
            context,
            icon: Icons.workspace_premium_outlined,
            label: 'Panduan Badge',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BadgeGuidePage(totalLikes: totalLikes),
              ),
            ),
          ),
          _item(
            context,
            icon: Icons.history_rounded,
            label: 'Aktivitas',
            onTap: () => _soon(context, 'Aktivitas'),
          ),
          _item(
            context,
            icon: Icons.verified_user_outlined,
            label: 'Perizinan Aplikasi',
            onTap: openAppSettings,
          ),
          _item(
            context,
            icon: Icons.language_rounded,
            label: 'Bahasa',
            onTap: () => _languageSheet(context),
          ),
          const SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.dark_mode_outlined),
            title: Text('Mode Gelap'),
            subtitle: Text('Segera hadir'),
            value: false,
            onChanged: null,
          ),
          _item(
            context,
            icon: Icons.info_outline_rounded,
            label: 'Tentang',
            onTap: () => _about(context),
          ),
          _item(
            context,
            icon: Icons.logout_rounded,
            label: 'Keluar',
            color: AppColors.danger600,
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: color == null ? null : TextStyle(color: color)),
      trailing: color == null
          ? const Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted)
          : null,
      onTap: onTap,
    );
  }

  void _soon(BuildContext context, String label) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label segera hadir.')));
  }

  void _languageSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Icon(Icons.check_rounded, color: AppColors.primary700),
              title: Text('Bahasa Indonesia'),
              subtitle: Text('Aktif'),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              child: Text('Bahasa lain segera hadir.'),
            ),
          ],
        ),
      ),
    );
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'AksesKu',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Platform berbagi informasi aksesibilitas.',
      children: const [
        SizedBox(height: AppSpacing.md),
        Text(
          'AksesKu membantu pengguna menemukan tempat yang ramah disabilitas.',
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk memakai AksesKu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger600,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    // Pop menu dulu supaya LoginPage dari AuthGate tidak tertutup rute ini.
    Navigator.of(context).popUntil((route) => route.isFirst);
    try {
      await repository?.signOut();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal keluar. Coba lagi.')),
      );
    }
  }
}
