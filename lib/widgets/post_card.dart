import 'package:material_ui/material_ui.dart';

import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import '../models/place_category.dart';
import '../models/post.dart';
import 'facility_badge.dart';
import 'poster_row.dart';
import 'skeleton.dart';
import '../l10n/l10n.dart';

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
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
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
                  tooltip: context.strings.postMenu,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                            context.strings.postedOn(
                              context.dateLabel(post.postedAt),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: isLiked
                          ? context.strings.unlike
                          : context.strings.like,
                      child: TextButton.icon(
                        onPressed: onLike,
                        style: TextButton.styleFrom(
                          foregroundColor: isLiked
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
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
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                          child: Text(context.strings.viewDetails),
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
                          label: Text(context.strings.navigation),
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

class _Cover extends StatelessWidget {
  const _Cover({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final category = post.category;

    return Semantics(
      image: true,
      label: context.strings.photoNumber((post.placeName).toString()),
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
                frameBuilder: SkeletonBlock.imageFrame,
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
                      context.categoryLabel(category),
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
