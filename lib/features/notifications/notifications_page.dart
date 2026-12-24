import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/level_badge.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/skeleton.dart';
import '../profile/user_posts_page.dart';
import '../../l10n/l10n.dart';

/// Kotak masuk: like, upgrade badge, dan keputusan moderasi.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, this.repository});

  final PlaceRepository? repository;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _items = <MobileNotification>[];

  bool _loading = true;
  PlaceDataException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = const PlaceDataException('Database belum dikonfigurasi.');
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await repository.fetchNotifications();
      await repository.markNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(items);
        _loading = false;
      });
    } on AuthRequiredException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = const PlaceDataException('Sesi berakhir. Silakan masuk lagi.');
      });
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _openPosts() {
    final repository = widget.repository;
    final user = repository?.currentUser;
    if (repository == null || user == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserPostsPage(
          repository: repository,
          userId: user.id,
          title: user.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        title: Text(context.strings.notifications),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final strings = context.strings;
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Row(
            children: [
              const LivingBlob(state: LivingBlobState.loading, size: 60),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(strings.loadingNotifications)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ExcludeSemantics(
            child: SkeletonRows(label: strings.loadingNotifications, count: 4),
          ),
        ],
      );
    }

    final error = _error;
    if (error != null || _items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            children: [
              LivingBlob(
                state: switch (error) {
                  null => LivingBlobState.empty,
                  NotificationConnectionException() => LivingBlobState.offline,
                  _ => LivingBlobState.error,
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                error == null
                    ? strings.noNotifications
                    : context.localizeMessage(error.message),
                textAlign: TextAlign.center,
              ),
              if (error != null) ...[
                const SizedBox(height: AppSpacing.md),
                FilledButton.tonal(
                  onPressed: _load,
                  child: Text(strings.retry),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final item = _items[index];
        return _NotificationCard(
          item: item,
          onTap: item.type == MobileNotificationType.like ? _openPosts : null,
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, this.onTap});

  final MobileNotification item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBadge = item.type == MobileNotificationType.badge;
    final isLike = item.type == MobileNotificationType.like;
    final strings = context.strings;
    final latest = item.actorNames.firstOrNull ?? strings.someone;
    final remaining = item.likeTotal - 1;
    final description = switch (item.type) {
      MobileNotificationType.badge => switch (item.level) {
        1 => strings.bronzeBadgeNotification,
        2 => strings.silverBadgeNotification,
        _ => strings.goldBadgeNotification,
      },
      MobileNotificationType.like =>
        remaining <= 0
            ? strings.likeNotification(latest)
            : strings.likesNotification(latest, remaining.toString()),
      MobileNotificationType.postRejected => strings.postRejectedNotification(
        item.placeName,
      ),
      MobileNotificationType.postRemoved => strings.postRemovedNotification(
        item.placeName,
      ),
    };

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              if (isBadge)
                LevelBadge(totalLikes: _badgeThreshold(item.level), size: 26)
              else if (isLike)
                _AvatarStack(item: item)
              else
                const Icon(Icons.flag_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                ),
              ),
              if (isLike && item.coverUrl.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.md),
                _Cover(url: item.coverUrl),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.item});

  final MobileNotification item;

  @override
  Widget build(BuildContext context) {
    final names = item.actorNames;
    final avatars = item.actorAvatars;

    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        children: [
          if (names.length > 1)
            Positioned(
              left: 0,
              bottom: 0,
              child: _avatar(
                context,
                key: const ValueKey('notification-avatar-1'),
                url: avatars.length > 1 ? avatars[1] : '',
                name: names[1],
              ),
            ),
          Positioned(
            right: 0,
            top: 0,
            child: _avatar(
              context,
              key: const ValueKey('notification-avatar-0'),
              url: avatars.isNotEmpty ? avatars.first : '',
              name: names.isEmpty ? '?' : names.first,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(
    BuildContext context, {
    required Key key,
    required String url,
    required String name,
  }) {
    const size = 30.0;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final fallback = Center(
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.primary800,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Container(
      key: key,
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary100,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 2,
        ),
      ),
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              fit: BoxFit.cover,
              frameBuilder: SkeletonBlock.imageFrame,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Icon(
        Icons.image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        size: 22,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          frameBuilder: SkeletonBlock.imageFrame,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

int _badgeThreshold(int level) => switch (level) {
  1 => 25,
  2 => 50,
  _ => 100,
};
