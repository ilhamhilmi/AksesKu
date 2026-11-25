import 'package:flutter/material.dart';

import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import '../models/place_category.dart';
import '../models/post.dart';
import 'facility_badge.dart';
import 'poster_row.dart';

/// Kartu postingan. Dipakai di Beranda, hasil Cari, dan popup Peta.
///
/// Stateless: state like dan navigasi diatur pemanggil lewat callback.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.isLiked,
    required this.onLike,
    required this.onDetail,
    required this.onNavigate,
    required this.onMenu,
    this.onProfile,
  });

  final Post post;
  final bool isLiked;
  final VoidCallback onLike;
  final VoidCallback onDetail;
  final VoidCallback onNavigate;
  final VoidCallback onMenu;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final likeCount = post.likeCount;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: PosterRow(
                    name: post.posterName,
                    avatarUrl: post.posterAvatarUrl,
                    onTap: onProfile,
                    posterLikeTotal: post.posterLikeTotal,
                  ),
                ),
                IconButton(
                  onPressed: onMenu,
                  tooltip: 'Menu postingan',
                  color: AppColors.inkMuted,
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ],
            ),
          ),
          _Cover(post: post),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.placeName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Diposting ${_formatDate(post.postedAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: isLiked ? 'Batalkan suka' : 'Suka',
                      child: TextButton.icon(
                        onPressed: onLike,
                        style: TextButton.styleFrom(
                          foregroundColor: isLiked
                              ? AppColors.primary700
                              : AppColors.inkMuted,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                        ),
                        icon: Icon(
                          isLiked
                              ? Icons.thumb_up_alt_rounded
                              : Icons.thumb_up_alt_outlined,
                          size: 18,
                        ),
                        label: Text('$likeCount'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  post.story,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                if (post.facilities.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final facility in post.facilities)
                        FacilityBadge(facility: facility),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: onDetail,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                          ),
                          child: const Text('Lihat Detail'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: onNavigate,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                          ),
                          icon: const Icon(Icons.navigation_rounded, size: 18),
                          label: const Text('Navigasi'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

class _Cover extends StatelessWidget {
  const _Cover({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final category = post.category;

    return Semantics(
      image: true,
      label: 'Foto ${post.placeName}',
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (post.coverImageUrl.isEmpty)
              _placeholder(category)
            else
              Image.network(
                post.coverImageUrl,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _placeholder(category),
                errorBuilder: (context, error, stack) => _placeholder(category),
              ),
            Positioned(
              left: AppSpacing.md,
              top: AppSpacing.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: category.strongColor,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(category.icon, size: 14, color: AppColors.inkInverse),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      category.label,
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: AppColors.inkInverse, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(PlaceCategory category) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(category.strongColor, AppColors.white, 0.2)!,
            category.strongColor,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          category.icon,
          size: 44,
          color: AppColors.inkInverse.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}
