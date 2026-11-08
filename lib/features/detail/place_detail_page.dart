import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_typography.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../widgets/facility_badge.dart';
import '../../widgets/poster_row.dart';
import '../navigation/open_navigation.dart';

/// Detail tempat yang dibuka dari tombol "Lihat Detail" di kartu timeline.
///
/// UI-only: galeri dan komentar masih contoh. State like disinkronkan ke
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
  final _comments = <_Comment>[
    const _Comment(
      author: 'Sari',
      text: 'Informasi ini sangat membantu. Terima kasih sudah berbagi!',
      time: '2 hari lalu',
    ),
    const _Comment(
      author: 'Budi',
      text: 'Aku pernah ke sini, akses masuknya memang mudah.',
      time: '1 hari lalu',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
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
      _showMessage('Sesi berakhir. Silakan masuk lagi.');
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _rollbackLike(wasLiked, beforeCount);
      _showMessage(error.message);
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

  void _sendComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _comments.add(_Comment(author: 'Kamu', text: text, time: 'Baru saja'));
      _commentController.clear();
    });
    FocusScope.of(context).unfocus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_commentScrollController.hasClients) return;
      _commentScrollController.jumpTo(
        _commentScrollController.position.maxScrollExtent,
      );
    });
  }

  Future<void> _report() async {
    final reported = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (context) => _ReportSheet(placeName: widget.post.placeName),
    );

    if (reported != true || !mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Laporan terkirim. Terima kasih.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final post = widget.post;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Detail Tempat'),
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
            name: post.posterName,
            subtitle: 'Diposting ${_formatDate(post.postedAt)}',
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
              'FASILITAS DISABILITAS',
              style: AppTypography.eyebrow.copyWith(color: AppColors.inkMuted),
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
                  message: _liked ? 'Batalkan suka' : 'Suka',
                  child: Semantics(
                    button: true,
                    selected: _liked,
                    label: 'Suka, $_likeCount orang',
                    excludeSemantics: true,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _likeBusy ? null : _toggleLike,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: _liked
                              ? AppColors.primary700
                              : AppColors.ink,
                          backgroundColor: _liked
                              ? AppColors.primary50
                              : AppColors.surface,
                          side: BorderSide(
                            color: _liked
                                ? AppColors.primary600
                                : AppColors.line,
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
                      foregroundColor: AppColors.danger700,
                      backgroundColor: AppColors.danger50,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.button),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Laporkan'),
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
              label: const Text('Navigasi ke tempat'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text('Komentar', style: theme.textTheme.titleMedium),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${_comments.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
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
                itemBuilder: (context, index) =>
                    _CommentTile(comment: _comments[index]),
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
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendComment(),
                  decoration: const InputDecoration(
                    hintText: 'Tulis komentar...',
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
                  message: 'Kirim komentar',
                  child: FilledButton(
                    onPressed: _sendComment,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.button),
                        ),
                      ),
                    ),
                    child: const Icon(Icons.send_rounded, size: 20),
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

class _Comment {
  const _Comment({
    required this.author,
    required this.text,
    required this.time,
  });

  final String author;
  final String text;
  final String time;
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final _Comment comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primary100,
          child: Text(
            comment.author.substring(0, 1),
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.primary800,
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
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    comment.time,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkMuted,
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
      ],
    );
  }
}

const _reportReasons = [
  'Informasi tidak akurat',
  'Konten tidak pantas',
  'Spam atau promosi',
  'Tidak relevan dengan aksesibilitas',
  'Lainnya',
];

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.placeName});

  final String placeName;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _selected = <String>{};
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Laporkan postingan',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              widget.placeName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final reason in _reportReasons)
              CheckboxListTile(
                value: _selected.contains(reason),
                onChanged: (checked) {
                  setState(() {
                    if (checked ?? false) {
                      _selected.add(reason);
                    } else {
                      _selected.remove(reason);
                    }
                  });
                },
                title: Text(reason, style: theme.textTheme.bodyMedium),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary600,
              ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Keterangan tambahan (opsional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.of(context).pop(true),
                child: const Text('Kirim laporan'),
              ),
            ),
          ],
        ),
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
            category.label,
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
        aspectRatio: 4 / 3,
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
                  label:
                      'Foto ${index + 1} dari ${photos.length}, '
                      '${post.placeName}',
                  child: photos[index].isEmpty
                      ? _placeholder()
                      : Image.network(
                          photos[index],
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          loadingBuilder: (context, child, progress) =>
                              progress == null ? child : _placeholder(),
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
                    label: 'Foto sebelumnya',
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
                    label: 'Foto berikutnya',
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
                    color: AppColors.ink.withValues(alpha: 0.62),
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
          color: AppColors.ink.withValues(alpha: enabled ? 0.55 : 0.18),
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
