import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_typography.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../l10n/l10n.dart';
import '../../widgets/delete_comment_dialog.dart';
import '../../widgets/facility_badge.dart';
import '../../widgets/level_badge.dart';
import '../../widgets/poster_row.dart';
import '../../widgets/report_sheet.dart';
import '../../widgets/button_loading_blob.dart';
import '../../widgets/skeleton.dart';
import '../navigation/open_navigation.dart';
import '../profile/profile_page.dart';

/// Detail tempat yang dibuka dari tombol "Lihat Detail" di kartu timeline.
///
/// State like disinkronkan ke
/// pemanggil lewat [onLikeChanged] supaya kartu di Beranda ikut berubah.
class PlaceDetailPage extends StatefulWidget {
  const PlaceDetailPage({
    super.key,
    required this.post,
    this.repository,
    this.initiallyLiked = false,
    this.onLikeChanged,
  });

  final Post post;
  final PlaceRepository? repository;
  final bool initiallyLiked;
  final void Function(bool liked, int likeCount)? onLikeChanged;

  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  late bool _liked = widget.initiallyLiked;
  late int _likeCount = widget.post.likeCount;
  bool _likeBusy = false;
  late List<String> _photos = widget.post.gallery;
  final _commentController = TextEditingController();
  final _commentScrollController = ScrollController();
  final _comments = <PlaceComment>[];
  final _deletingComments = <String>{};
  bool _loadingComments = false;
  bool _sendingComment = false;
  String? _commentError;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
    _loadComments();
  }

  Future<void> _loadComments() async {
    final repository = widget.repository;
    if (repository == null || _loadingComments || _sendingComment) return;
    setState(() {
      _loadingComments = true;
      _commentError = null;
    });
    try {
      final comments = await repository.fetchComments(widget.post.id);
      if (!mounted) return;
      setState(
        () => _comments
          ..clear()
          ..addAll(comments),
      );
    } on PlaceDataException catch (error) {
      if (mounted) setState(() => _commentError = error.message);
    } finally {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _loadPhotos() async {
    final repository = widget.repository;
    if (repository == null) return;

    try {
      final urls = await repository.fetchPhotoUrls(widget.post.id);
      if (!mounted || urls.isEmpty) return;
      setState(() => _photos = urls);
    } on PlaceDataException {
      // Galeri tetap memakai cover dari feed.
    }
  }

  Future<void> _deleteComment(PlaceComment comment) async {
    final repository = widget.repository;
    if (repository?.currentUser?.id != comment.authorId ||
        !_deletingComments.add(comment.id)) {
      return;
    }
    setState(() {});
    final deleted = await confirmAndDeleteComment(
      context,
      repository!,
      comment.id,
    );
    if (!mounted) return;
    setState(() {
      _deletingComments.remove(comment.id);
      if (deleted) _comments.removeWhere((item) => item.id == comment.id);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentScrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;

    final repository = widget.repository;
    final wasLiked = _liked;
    final beforeCount = _likeCount;

    if (repository == null) {
      setState(() {
        _liked = !_liked;
        _likeCount += _liked ? 1 : -1;
      });
      widget.onLikeChanged?.call(_liked, _likeCount);
      return;
    }

    setState(() {
      _likeBusy = true;
      _liked = !_liked;
      _likeCount += _liked ? 1 : -1;
    });
    widget.onLikeChanged?.call(_liked, _likeCount);

    try {
      final result = await repository.toggleLike(widget.post.id);
      if (!mounted) return;
      setState(() {
        _liked = result.liked;
        _likeCount = result.likeCount;
      });
      widget.onLikeChanged?.call(_liked, _likeCount);
    } on AuthRequiredException {
      if (!mounted) return;
      _rollbackLike(wasLiked, beforeCount);
      _showMessage(context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _rollbackLike(wasLiked, beforeCount);
      _showMessage(context.localizeMessage(error.message));
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  void _rollbackLike(bool wasLiked, int count) {
    setState(() {
      _liked = wasLiked;
      _likeCount = count;
    });
    widget.onLikeChanged?.call(_liked, _likeCount);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sendComment() async {
    final repository = widget.repository;
    if (repository == null ||
        _sendingComment ||
        _loadingComments ||
        _commentError != null) {
      return;
    }
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() => _sendingComment = true);
    try {
      final comment = await repository.sendComment(widget.post.id, text);
      if (!mounted) return;
      if (_commentController.text.trim() == text) _commentController.clear();
      setState(() => _comments.add(comment));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_commentScrollController.hasClients) return;
        _commentScrollController.jumpTo(
          _commentScrollController.position.maxScrollExtent,
        );
      });
    } on AuthRequiredException {
      if (mounted) _showMessage(context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (mounted) _showMessage(context.localizeMessage(error.message));
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  Future<void> _report() async {
    final reported = await showReportSheet(context, widget.post.placeName);
    if (!reported || !mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.strings.reportSent)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final post = widget.post;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: context.strings.back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(context.strings.placeDetails),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxxl + bottomInset,
        ),
        children: [
          _PhotoCarousel(post: post, photos: _photos),
          const SizedBox(height: AppSpacing.lg),
          PosterRow(
            avatarUrl: post.posterAvatarUrl,
            onTap: profileLink(context, widget.repository, post.posterId),
            name: post.posterName,
            subtitle: context.strings.postedOn(
              context.dateLabel(post.postedAt),
            ),
            posterLikeTotal: post.posterLikeTotal,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(post.placeName, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: _CategoryPill(category: post.category),
          ),
          if (post.facilities.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              context.strings.accessibilityHeading,
              style: AppTypography.eyebrow.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final facility in post.facilities)
                  FacilityBadge(facility: facility),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(post.story, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: _liked
                      ? context.strings.unlike
                      : context.strings.like,
                  child: Semantics(
                    button: true,
                    selected: _liked,
                    label: context.strings.likedByPeople(
                      (_likeCount).toString(),
                    ),
                    excludeSemantics: true,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _likeBusy ? null : _toggleLike,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: _liked
                              ? theme.colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onSurface,
                          backgroundColor: _liked
                              ? theme.colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.surface,
                          side: BorderSide(
                            color: _liked
                                ? theme.colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        icon: Icon(
                          _liked
                              ? Icons.thumb_up_alt_rounded
                              : Icons.thumb_up_alt_outlined,
                          size: 18,
                        ),
                        label: Text('$_likeCount'),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextButton.icon(
                    onPressed: _report,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: theme.colorScheme.onErrorContainer,
                      backgroundColor: theme.colorScheme.errorContainer,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.button),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(context.strings.report),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: () => openNavigationForPost(context, post),
              icon: const Icon(Icons.navigation_rounded, size: 20),
              label: Text(context.strings.navigateToPlace),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(
                context.strings.comments,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${_comments.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_loadingComments)
            SkeletonRows(label: context.strings.loadingComments)
          else if (_commentError != null)
            TextButton(
              onPressed: _loadComments,
              child: Text(
                context.strings.errorWithRetry(
                  context.localizeMessage(_commentError!),
                ),
              ),
            )
          else if (_comments.isEmpty)
            Text(
              context.strings.noCommentActivity,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: Scrollbar(
                controller: _commentScrollController,
                thumbVisibility: _comments.length > 3,
                child: ListView.separated(
                  controller: _commentScrollController,
                  primary: false,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const ClampingScrollPhysics(),
                  itemCount: _comments.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final comment = _comments[index];
                    final owned =
                        widget.repository?.currentUser?.id == comment.authorId;
                    return _CommentTile(
                      comment: comment,
                      onDelete: owned && !_deletingComments.contains(comment.id)
                          ? () => _deleteComment(comment)
                          : null,
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 500,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendComment(),
                  decoration: InputDecoration(
                    hintText: context.strings.writeComment,
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 48,
                height: 48,
                child: Tooltip(
                  message: _sendingComment
                      ? context.strings.sendingComment
                      : context.strings.sendComment,
                  excludeFromSemantics: _sendingComment,
                  child: FilledButton(
                    onPressed:
                        widget.repository == null ||
                            _sendingComment ||
                            _loadingComments ||
                            _commentError != null
                        ? null
                        : _sendComment,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.button),
                        ),
                      ),
                    ),
                    child: _sendingComment
                        ? ButtonLoadingBlob(
                            label: context.strings.sendingComment,
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, this.onDelete});

  final PlaceComment comment;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarUrl = comment.avatarUrl?.trim();

    return InkWell(
      onLongPress: onDelete,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundImage: avatarUrl == null || avatarUrl.isEmpty
                ? null
                : NetworkImage(avatarUrl),
            child: Text(
              comment.author.characters.first,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        comment.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (comment.authorLikeTotal >=
                        BadgeLevel.bronze.minimumLikes)
                      LevelBadge(totalLikes: comment.authorLikeTotal, size: 16),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      context.dateLabel(comment.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(comment.text, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: context.strings.deleteComment,
              onPressed: onDelete,
              icon: const Icon(Icons.more_vert),
            ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.category});

  final PlaceCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel({required this.post, required this.photos});

  final Post post;
  final List<String> photos;

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    final photos = widget.photos;
    if (index < 0 || index >= photos.length) return;

    _controller.animateToPage(
      index,
      duration: AppMotion.base,
      curve: AppMotion.easeSoft,
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final photos = widget.photos;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: photos.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) {
                return Semantics(
                  image: true,
                  label: context.strings.photoIndex(
                    (index + 1).toString(),
                    (photos.length).toString(),
                    (post.placeName).toString(),
                  ),
                  child: photos[index].isEmpty
                      ? _placeholder()
                      : Image.network(
                          photos[index],
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          frameBuilder: SkeletonBlock.imageFrame,
                          errorBuilder: (context, error, stack) =>
                              _placeholder(),
                        ),
                );
              },
            ),
            if (photos.length > 1) ...[
              Positioned(
                left: AppSpacing.sm,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _CarouselButton(
                    icon: Icons.chevron_left_rounded,
                    label: context.strings.previousPhoto,
                    onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                  ),
                ),
              ),
              Positioned(
                right: AppSpacing.sm,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _CarouselButton(
                    icon: Icons.chevron_right_rounded,
                    label: context.strings.nextPhoto,
                    onPressed: _index < photos.length - 1
                        ? () => _goTo(_index + 1)
                        : null,
                  ),
                ),
              ),
              Positioned(
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${_index + 1}/${photos.length}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.inkInverse,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    final category = widget.post.category;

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

class _CarouselButton extends StatelessWidget {
  const _CarouselButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Material(
          color: Theme.of(context).colorScheme.onSurface
              .withValues(alpha: enabled ? 0.55 : 0.18),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icon,
                size: 24,
                color: AppColors.inkInverse.withValues(
                  alpha: enabled ? 1 : 0.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
