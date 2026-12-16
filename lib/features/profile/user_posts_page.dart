import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../../widgets/post_menu.dart';
import '../../widgets/skeleton.dart';
import '../detail/place_detail_page.dart';
import '../navigation/open_navigation.dart';
import 'profile_page.dart';
import '../../l10n/l10n.dart';

/// Feed vertikal berisi semua postingan satu pengguna.
class UserPostsPage extends StatefulWidget {
  const UserPostsPage({
    super.key,
    required this.repository,
    required this.userId,
    required this.title,
    this.initialPostId,
  });

  final PlaceRepository repository;
  final String userId;
  final String title;
  final String? initialPostId;

  @override
  State<UserPostsPage> createState() => _UserPostsPageState();
}

class _UserPostsPageState extends State<UserPostsPage> {
  final _posts = <Post>[];
  final _likedIds = <String>{};
  final _likePending = <String>{};

  static const _centerKey = ValueKey('user-posts-center');
  int _startIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final posts = await widget.repository.fetchFeed(
        limit: 100,
        userId: widget.userId,
      );
      final liked = await widget.repository.fetchLikedPlaceIds(
        posts.map((post) => post.id),
      );
      if (!mounted) return;
      final selectedIndex = posts.indexWhere(
        (post) => post.id == widget.initialPostId,
      );
      setState(() {
        _startIndex = selectedIndex < 0 ? 0 : selectedIndex;
        _posts
          ..clear()
          ..addAll(posts);
        _likedIds
          ..clear()
          ..addAll(liked);
        _loading = false;
      });
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _toggleLike(Post post) async {
    if (_likePending.contains(post.id)) return;
    final index = _posts.indexWhere((item) => item.id == post.id);
    if (index < 0) return;

    final wasLiked = _likedIds.contains(post.id);
    final beforeCount = _posts[index].likeCount;

    setState(() {
      _likePending.add(post.id);
      if (wasLiked) {
        _likedIds.remove(post.id);
      } else {
        _likedIds.add(post.id);
      }
      _posts[index] = _posts[index].withLikeCount(
        beforeCount + (wasLiked ? -1 : 1),
      );
    });

    try {
      final result = await widget.repository.toggleLike(post.id);
      if (!mounted) return;
      setState(() {
        if (result.liked) {
          _likedIds.add(post.id);
        } else {
          _likedIds.remove(post.id);
        }
        _posts[index] = _posts[index].withLikeCount(result.likeCount);
      });
    } on AuthRequiredException {
      if (!mounted) return;
      _rollback(post.id, wasLiked, beforeCount);
      _showMessage(context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _rollback(post.id, wasLiked, beforeCount);
      _showMessage(context.localizeMessage(error.message));
    } finally {
      if (mounted) setState(() => _likePending.remove(post.id));
    }
  }

  void _rollback(String id, bool wasLiked, int count) {
    final index = _posts.indexWhere((item) => item.id == id);
    if (index < 0) return;
    setState(() {
      if (wasLiked) {
        _likedIds.add(id);
      } else {
        _likedIds.remove(id);
      }
      _posts[index] = _posts[index].withLikeCount(count);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openDetail(Post post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailPage(
          post: post,
          repository: widget.repository,
          initiallyLiked: _likedIds.contains(post.id),
          onLikeChanged: (liked, likeCount) {
            final index = _posts.indexWhere((item) => item.id == post.id);
            if (index < 0) return;
            setState(() {
              if (liked) {
                _likedIds.add(post.id);
              } else {
                _likedIds.remove(post.id);
              }
              _posts[index] = _posts[index].withLikeCount(likeCount);
            });
          },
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
        title: Text(widget.title),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: const [
          PostSkeleton(),
          SizedBox(height: AppSpacing.lg),
          PostSkeleton(label: ''),
        ],
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            context.localizeMessage(_error!),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_posts.isEmpty) {
      return Center(child: Text(context.strings.noPosts));
    }

    // The center sliver starts at scroll offset zero. Newer cards grow
    // above it, so both sides stay lazy even with variable-height cards.
    return CustomScrollView(
      center: _centerKey,
      slivers: [
        if (_startIndex > 0)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.lg - AppSpacing.md,
            ),
            sliver: SliverList.separated(
              itemCount: _startIndex,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
              itemBuilder: (context, index) =>
                  _buildPost(_posts[_startIndex - 1 - index]),
            ),
          ),
        SliverPadding(
          key: _centerKey,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          sliver: SliverList.separated(
            itemCount: _posts.length - _startIndex,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
            itemBuilder: (context, index) =>
                _buildPost(_posts[_startIndex + index]),
          ),
        ),
      ],
    );
  }

  Widget _buildPost(Post post) {
    return PostCard(
      key: ValueKey(post.id),
      onProfile: profileLink(context, widget.repository, post.posterId),
      post: post,
      isLiked: _likedIds.contains(post.id),
      onLike: () => _toggleLike(post),
      onDetail: () => _openDetail(post),
      onNavigate: () => openNavigationForPost(context, post),
      onMenu: () => showPostMenu(
        context,
        post: post,
        repository: widget.repository,
        onDeleted: () => setState(() {
          final index = _posts.indexWhere((item) => item.id == post.id);
          if (index < 0) return;
          _posts.removeAt(index);
          _likedIds.remove(post.id);
          if (index < _startIndex ||
              (_startIndex > 0 && _startIndex == _posts.length)) {
            _startIndex--;
          }
        }),
      ),
    );
  }
}
