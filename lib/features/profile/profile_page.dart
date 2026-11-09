import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/level_badge.dart';
import '../menu/menu_page.dart';
import 'user_posts_page.dart';

/// Profil pengguna: identitas, statistik, dan grid postingan.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.repository, this.refreshToken = 0});

  final PlaceRepository? repository;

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
      final profile = await repository.fetchUserProfile(user.id);
      if (!mounted) return;
      setState(() {
        _profile = profile;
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

  void _notReady(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
          userId: user.id,
          title: name.isEmpty ? user.name : name,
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
    final profileName = (_profile?.name ?? '').trim();
    final displayName = profileName.isEmpty ? user.name : profileName;
    final avatarUrl = _profile?.avatarUrl ?? user.avatarUrl;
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
                          '@${user.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      LevelBadge(totalLikes: _profile?.totalLikes ?? 0),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => MenuPage(
                        repository: widget.repository,
                        totalLikes: _profile?.totalLikes ?? 0,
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
                          count: _profile?.postCount ?? 0,
                          label: 'Postingan',
                        ),
                      ),
                      Expanded(
                        child: _Stat(
                          count: _profile?.totalLikes ?? 0,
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
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _notReady('Edit profil segera hadir.'),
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
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary700),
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
                  errorBuilder: (_, _, _) => const _ThumbPlaceholder(),
                ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.count, required this.label});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
