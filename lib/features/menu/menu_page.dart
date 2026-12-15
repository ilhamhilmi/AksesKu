import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/config/app_preferences.dart';
import '../../core/config/browse_location.dart';
import '../../core/data/place_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import '../../widgets/level_badge.dart';
import '../activity/activity_page.dart';
import '../help/help_center_page.dart';
import '../notifications/notifications_page.dart';
import '../onboarding/browse_location_options.dart';
import 'badge_guide_page.dart';

/// Menu hamburger dari halaman profil.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key, this.repository, this.totalLikes});

  final PlaceRepository? repository;
  final int? totalLikes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = repository?.currentUser;
    final preferences = AppPreferences.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.strings.settings)),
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
                  backgroundColor: scheme.primaryContainer,
                  foregroundImage: user.avatarUrl?.isNotEmpty == true
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: Text(
                    user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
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
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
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
            Divider(
              height: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ],
          _item(
            context,
            icon: Icons.notifications_outlined,
            label: context.strings.notifications,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotificationsPage(repository: repository),
              ),
            ),
          ),
          _item(
            context,
            icon: Icons.workspace_premium_outlined,
            label: context.strings.badgeGuide,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BadgeGuidePage(totalLikes: totalLikes),
              ),
            ),
          ),
          _item(
            context,
            icon: Icons.history_rounded,
            label: context.strings.activity,
            onTap: () {
              final repository = this.repository;
              if (repository == null || user == null) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityPage(repository: repository),
                ),
              );
            },
          ),
          _item(
            context,
            icon: Icons.verified_user_outlined,
            label: context.strings.appPermissions,
            onTap: openAppSettings,
          ),
          _item(
            context,
            icon: Icons.location_on_outlined,
            label: context.strings.browseLocation,
            subtitle: preferences == null
                ? null
                : _browseLocationLabel(context, preferences.browseLocation),
            onTap: () {
              if (preferences != null) {
                _browseLocationSheet(context, preferences);
              }
            },
          ),
          _item(
            context,
            icon: Icons.language_rounded,
            label: context.strings.language,
            onTap: () {
              if (preferences != null) _languageSheet(context, preferences);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(context.strings.darkMode),
            value: preferences?.dark ?? false,
            onChanged: preferences?.setDark,
          ),
          _item(
            context,
            icon: Icons.help_outline_rounded,
            label: context.strings.helpCenter,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HelpCenterPage()),
            ),
          ),
          _item(
            context,
            icon: Icons.info_outline_rounded,
            label: context.strings.about,
            onTap: () => _about(context),
          ),
          _item(
            context,
            icon: Icons.logout_rounded,
            label: context.strings.signOut,
            color: Theme.of(context).colorScheme.error,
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
    String? subtitle,
    Color? color,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: color == null ? null : TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: color == null
          ? Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          : null,
      onTap: onTap,
    );
  }

  String _browseLocationLabel(BuildContext context, BrowseLocation location) {
    final strings = context.strings;
    return switch (location.scope) {
      BrowseLocationScope.nearby =>
        '${strings.onboardingNearby} · ${location.radiusKm} km',
      BrowseLocationScope.area => location.areaName!,
      BrowseLocationScope.everywhere => strings.onboardingEverywhere,
    };
  }

  Future<void> _browseLocationSheet(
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
              BrowseLocationOptions(preferences: preferences),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _languageSheet(
    BuildContext context,
    AppPreferences preferences,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in const {
              'id': 'Bahasa Indonesia',
              'en': 'English',
            }.entries)
              ListTile(
                leading: Icon(
                  preferences.language == entry.key
                      ? Icons.check_rounded
                      : Icons.language_rounded,
                ),
                title: Text(entry.value),
                subtitle: preferences.language == entry.key
                    ? Text(context.strings.active)
                    : null,
                onTap: () => Navigator.of(context).pop(entry.key),
              ),
          ],
        ),
      ),
    );
    if (selected != null && context.mounted) {
      await preferences.setLanguage(selected);
    }
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'AksesKu',
      applicationVersion: '1.0.0',
      applicationLegalese: context.strings.aboutTagline,
      children: [
        SizedBox(height: AppSpacing.md),
        Text(context.strings.aboutBody),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.strings.signOutTitle),
        content: Text(context.strings.signOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.strings.signOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final errorMessage = context.strings.signOutFailed;
    // Pop menu dulu supaya LoginPage dari AuthGate tidak tertutup rute ini.
    Navigator.of(context).popUntil((route) => route.isFirst);
    try {
      await repository?.signOut();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }
}
