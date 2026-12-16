import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/post_thumbnail.dart';
import '../../widgets/level_badge.dart';
import '../../widgets/skeleton.dart';
import '../menu/menu_page.dart';
import 'edit_profile_page.dart';
import 'user_posts_page.dart';
import '../../l10n/l10n.dart';

VoidCallback? profileLink(
  BuildContext context,
  PlaceRepository? repository,
  String? userId,
) {
  if (repository == null || userId == null) return null;
  return () => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(context.strings.profile)),
        body: ProfilePage(repository: repository, userId: userId),
      ),
    ),
  );
}

/// Profil pengguna: identitas, statistik, dan grid postingan.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.repository,
    this.userId,
    this.onEdited,
    this.refreshToken = 0,
  });

  final PlaceRepository? repository;
  final String? userId;
  final VoidCallback? onEdited;

  /// Berubah saat ada postingan baru; memicu muat ulang profil.
  final int refreshToken;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfileData? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) _load();
  }

  Future<void> _load() async {
    final user = widget.repository?.currentUser;
    final repository = widget.repository;
    if (user == null || repository == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final profile = await repository.fetchUserProfile(
        widget.userId ?? user.id,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _error = null;
        _loading = false;
      });
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _edit(AuthUser profile) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditProfilePage(repository: widget.repository!, profile: profile),
      ),
    );
    if (mounted && saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const LivingBlob(state: LivingBlobState.success, size: 44),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(context.strings.profileSaved)),
            ],
          ),
        ),
      );
      if (widget.onEdited != null) {
        widget.onEdited!();
      } else {
        await _load();
      }
    }
  }

  Future<void> _openPosts(String postId) async {
    final repository = widget.repository;
    final user = repository?.currentUser;
    if (repository == null || user == null) return;

    final name = (_profile?.name ?? '').trim();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserPostsPage(
          repository: repository,
          userId: widget.userId ?? user.id,
          title: name.isEmpty ? context.strings.posts : name,
          initialPostId: postId,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.repository?.currentUser;
    if (user == null) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Center(child: Text(context.strings.notSignedIn)),
      );
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final own = widget.userId == null || widget.userId == user.id;
    final displayName = _profile?.name ?? (own ? user.name : '');
    final username = _profile?.username ?? (own ? user.username : '');
    final avatarUrl = _profile?.avatarUrl ?? (own ? user.avatarUrl : null);
    final posts = _profile?.posts ?? const <UserPostThumb>[];
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final panelColor = isDark ? colors.primaryContainer : colors.primary;
    final panelText = isDark ? colors.onPrimaryContainer : colors.onPrimary;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.hero + AppSpacing.section + bottomInset,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: panelColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                username.isEmpty
                                    ? context.strings.profile
                                    : '@$username',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: panelText,
                                ),
                              ),
                            ),
                            LevelBadge(totalLikes: _profile?.totalLikes ?? 0),
                          ],
                        ),
                      ),
                      if (own)
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => MenuPage(
                                repository: widget.repository,
                                totalLikes: _profile?.totalLikes,
                              ),
                            ),
                          ),
                          tooltip: context.strings.menu,
                          color: panelText,
                          icon: const Icon(Icons.menu_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const avatarSpace = 84 + AppSpacing.lg;
                      final stacked =
                          constraints.maxWidth <
                          avatarSpace +
                              MediaQuery.textScalerOf(context).scale(156);
                      return Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.lg,
                        runSpacing: AppSpacing.md,
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: panelText,
                            child: CircleAvatar(
                              radius: 38,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              backgroundImage:
                                  avatarUrl == null || avatarUrl.isEmpty
                                  ? null
                                  : NetworkImage(avatarUrl),
                              child: avatarUrl == null || avatarUrl.isEmpty
                                  ? Text(
                                      displayName.isEmpty
                                          ? '?'
                                          : displayName[0].toUpperCase(),
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onPrimaryContainer,
                                          ),
                                    )
                                  : null,
                            ),
                          ),
                          SizedBox(
                            width: stacked
                                ? constraints.maxWidth
                                : constraints.maxWidth - avatarSpace,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _Stat(
                                    count: _loading
                                        ? null
                                        : _profile?.postCount ?? 0,
                                    label: context.strings.posts,
                                    color: panelText,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: _Stat(
                                    count: _loading
                                        ? null
                                        : _profile?.totalLikes ?? 0,
                                    label: context.strings.likes,
                                    color: panelText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: panelText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (own)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: colors.surface,
                          foregroundColor: colors.onSurface,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _profile == null
                            ? null
                            : () => _edit(
                                AuthUser(
                                  id: user.id,
                                  name: displayName,
                                  username: username,
                                  avatarUrl: avatarUrl,
                                ),
                              ),
                        child: Text(context.strings.editProfile),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Icon(
                  Icons.grid_on_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(context.strings.posts, style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildGrid(posts, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(List<UserPostThumb> posts, ThemeData theme) {
    if (_loading) {
      return Semantics(
        label: context.strings.loadingProfile,
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          children: List.filled(6, const SkeletonBlock(radius: 0)),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          context.localizeMessage(_error!),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      );
    }

    if (posts.isEmpty) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Text(
          context.strings.noPosts,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return GestureDetector(
          onTap: () => _openPosts(post.id),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.md),
            child: PostThumbnail(url: post.coverUrl),
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.count, required this.label, required this.color});

  final int? count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count == null)
          const SkeletonBlock(width: 32, height: 24)
        else
          Text(
            '$count',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
