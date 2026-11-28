import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/level_badge.dart';
import '../../widgets/skeleton.dart';
import '../menu/menu_page.dart';
import 'edit_profile_page.dart';
import 'user_posts_page.dart';

VoidCallback? profileLink(
  BuildContext context,
  PlaceRepository? repository,
  String? userId,
) {
  if (repository == null || userId == null) return null;
  return () => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Profil')),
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
      if (widget.onEdited != null) {
        widget.onEdited!();
      } else {
        await _load();
      }
    }
  }

  Future<void> _openPosts() async {
    final repository = widget.repository;
    final user = repository?.currentUser;
    if (repository == null || user == null) return;

    final name = (_profile?.name ?? '').trim();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserPostsPage(
          repository: repository,
          userId: widget.userId ?? user.id,
          title: name.isEmpty ? 'Postingan' : name,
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
      return const ColoredBox(
        color: AppColors.canvas,
        child: Center(child: Text('Belum masuk.')),
      );
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final own = widget.userId == null || widget.userId == user.id;
    final displayName = _profile?.name ?? (own ? user.name : '');
    final username = _profile?.username ?? (own ? user.username : '');
    final avatarUrl = _profile?.avatarUrl ?? (own ? user.avatarUrl : null);
    final posts = _profile?.posts ?? const <UserPostThumb>[];

    return ColoredBox(
      color: AppColors.canvas,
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
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          username.isEmpty ? 'Profil' : '@$username',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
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
                    tooltip: 'Menu',
                    icon: const Icon(Icons.menu_rounded),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primary100,
                  backgroundImage: avatarUrl == null || avatarUrl.isEmpty
                      ? null
                      : NetworkImage(avatarUrl),
                  child: avatarUrl == null || avatarUrl.isEmpty
                      ? Text(
                          displayName.isEmpty
                              ? '?'
                              : displayName[0].toUpperCase(),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.primary700,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          count: _loading ? null : _profile?.postCount ?? 0,
                          label: 'Postingan',
                        ),
                      ),
                      Expanded(
                        child: _Stat(
                          count: _loading ? null : _profile?.totalLikes ?? 0,
                          label: 'Like',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(displayName, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            if (own)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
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
                  child: const Text('Edit profil'),
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            const Divider(height: 1, color: AppColors.line),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.grid_on_rounded,
                  size: 18,
                  color: AppColors.inkMuted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('Postingan', style: theme.textTheme.titleSmall),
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
        label: 'Memuat profil',
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
          children: List.filled(6, const SkeletonBlock(radius: 0)),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.danger600,
          ),
        ),
      );
    }

    if (posts.isEmpty) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Text(
          'Belum ada postingan.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.inkMuted,
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return GestureDetector(
          onTap: _openPosts,
          child: post.coverUrl.isEmpty
              ? const _ThumbPlaceholder()
              : Image.network(
                  post.coverUrl,
                  fit: BoxFit.cover,
                  frameBuilder: SkeletonBlock.imageFrame,
                  errorBuilder: (_, _, _) => const _ThumbPlaceholder(),
                ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.count, required this.label});

  final int? count;
  final String label;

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
            ),
          ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceMuted,
      child: Icon(Icons.image_outlined, color: AppColors.inkMuted),
    );
  }
}
