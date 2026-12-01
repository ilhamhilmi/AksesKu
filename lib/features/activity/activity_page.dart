import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import '../../models/post.dart';
import '../../widgets/delete_comment_dialog.dart';
import '../../widgets/post_thumbnail.dart';
import '../../widgets/skeleton.dart';
import '../detail/place_detail_page.dart';

enum _ActivityTab { liked, comments }

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, required this.repository});

  final PlaceRepository repository;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  static const _pageSize = 30;
  final _items = <({Post post, PlaceComment? comment, bool liked})>[];
  final _deleting = <String>{};
  _ActivityTab _tab = _ActivityTab.liked;
  int _request = 0;
  int _offset = 0;
  bool _loading = false;
  bool _loadFailed = false;
  bool _sessionExpired = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loading || !_hasMore)) return;
    final request = ++_request;
    final offset = reset ? 0 : _offset;
    setState(() {
      _loading = true;
      _loadFailed = false;
      _sessionExpired = false;
    });

    try {
      final List<({Post post, PlaceComment? comment, bool liked})> page;
      if (_tab == _ActivityTab.liked) {
        final posts = await widget.repository.fetchLikedPosts(
          limit: _pageSize,
          offset: offset,
        );
        page = [
          for (final post in posts) (post: post, comment: null, liked: true),
        ];
      } else {
        page = await widget.repository.fetchCommentActivity(
          limit: _pageSize,
          offset: offset,
        );
      }
      if (!mounted || request != _request) return;
      setState(() {
        if (reset) _items.clear();
        final existing = {
          for (final item in _items) item.comment?.id ?? item.post.id,
        };
        _items.addAll(
          page.where((item) => existing.add(item.comment?.id ?? item.post.id)),
        );
        _offset = offset + page.length;
        _hasMore = page.length == _pageSize;
      });
    } on AuthRequiredException {
      if (!mounted || request != _request) return;
      setState(() {
        _items.clear();
        _sessionExpired = true;
        _loadFailed = true;
      });
    } on PlaceDataException {
      if (!mounted || request != _request) return;
      setState(() => _loadFailed = true);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _openPost(Post post, bool liked) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailPage(
          post: post,
          repository: widget.repository,
          initiallyLiked: liked,
        ),
      ),
    );
    if (mounted) await _load(reset: true);
  }

  Future<void> _delete(PlaceComment comment) async {
    if (!_deleting.add(comment.id)) return;
    setState(() {});
    final deleted = await confirmAndDeleteComment(
      context,
      widget.repository,
      comment.id,
    );
    if (!mounted) return;
    setState(() {
      _deleting.remove(comment.id);
      if (deleted) _items.removeWhere((item) => item.comment?.id == comment.id);
    });
    if (deleted && _tab == _ActivityTab.comments) await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Scaffold(
      appBar: AppBar(title: Text(strings.activity)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SegmentedButton<_ActivityTab>(
              segments: [
                ButtonSegment(
                  value: _ActivityTab.liked,
                  label: Text(strings.liked),
                ),
                ButtonSegment(
                  value: _ActivityTab.comments,
                  label: Text(strings.comments),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (selection) {
                if (selection.single == _tab) return;
                setState(() {
                  _tab = selection.single;
                  _items.clear();
                  _offset = 0;
                });
                unawaited(_load(reset: true));
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (_tab == _ActivityTab.liked)
                    SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 2,
                            mainAxisSpacing: 2,
                          ),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return Semantics(
                          label: item.post.placeName,
                          button: true,
                          child: InkWell(
                            onTap: () => _openPost(item.post, item.liked),
                            child: PostThumbnail(url: item.post.coverImageUrl),
                          ),
                        );
                      },
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.page,
                      ),
                      sliver: SliverList.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final comment = item.comment!;
                          return _CommentCard(
                            comment: comment,
                            post: item.post,
                            onTap: () => _openPost(item.post, item.liked),
                            onDelete: _deleting.contains(comment.id)
                                ? null
                                : () => _delete(comment),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: Center(
                        child: switch ((
                          _loading,
                          _loadFailed,
                          _items.isEmpty,
                          _hasMore,
                        )) {
                          (true, _, _, _) => SkeletonRows(
                            label: strings.loadingActivity,
                          ),
                          (_, true, _, _) => Column(
                            children: [
                              Text(
                                _sessionExpired
                                    ? strings.sessionExpired
                                    : strings.activityLoadFailed,
                              ),
                              TextButton(
                                onPressed: () => _load(reset: true),
                                child: Text(strings.retry),
                              ),
                            ],
                          ),
                          (_, _, true, _) => Text(
                            _tab == _ActivityTab.liked
                                ? strings.noLikedPosts
                                : strings.noCommentActivity,
                          ),
                          (_, _, _, true) => TextButton(
                            onPressed: _load,
                            child: Text(strings.loadMore),
                          ),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.comment,
    required this.post,
    required this.onTap,
    required this.onDelete,
  });

  final PlaceComment comment;
  final Post post;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final date = material.formatMediumDate(comment.createdAt);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(comment.createdAt),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onDelete,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(comment.text),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$date · $time',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.strings.deleteComment,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.button),
                child: SizedBox.square(
                  dimension: 64,
                  child: PostThumbnail(url: post.coverImageUrl),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
