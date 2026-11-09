import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_typography.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../../widgets/post_menu.dart';
import '../detail/place_detail_page.dart';
import '../navigation/open_navigation.dart';

/// Beranda: timeline postingan orang lain dari Supabase.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.repository, this.refreshToken = 0});

  final PlaceRepository? repository;

  /// Berubah saat ada postingan baru; memicu muat ulang feed.
  final int refreshToken;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _pageSize = 20;

  final _scrollController = ScrollController();
  final _posts = <Post>[];
  final _likedIds = <String>{};
  final _likePending = <String>{};

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken == oldWidget.refreshToken) return;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _loadFirstPage(showLoading: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage({bool showLoading = true}) async {
    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'Database belum dikonfigurasi.';
      });
      return;
    }

    if (showLoading) setState(() => _loading = true);
    try {
      final posts = await repository.fetchFeed(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(posts);
        _hasMore = posts.length == _pageSize;
        _error = null;
        _loading = false;
      });
      await _syncLikedIds(posts, replace: true);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_posts.isEmpty) {
        setState(() => _error = error.message);
      } else {
        _showMessage(error.message);
      }
    }
  }

  Future<void> _loadMore() async {
    final repository = widget.repository;
    if (repository == null ||
        _loading ||
        _loadingMore ||
        !_hasMore ||
        _error != null) {
      return;
    }

    setState(() => _loadingMore = true);
    try {
      final posts = await repository.fetchFeed(
        limit: _pageSize,
        offset: _posts.length,
      );
      if (!mounted) return;
      setState(() {
        _posts.addAll(posts);
        _hasMore = posts.length == _pageSize;
        _loadingMore = false;
      });
      await _syncLikedIds(posts);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      _showMessage(error.message);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 400) _loadMore();
  }

  Future<void> _syncLikedIds(
    Iterable<Post> posts, {
    bool replace = false,
  }) async {
    final repository = widget.repository;
    if (repository == null || posts.isEmpty) return;

    final liked = await repository.fetchLikedPlaceIds(posts.map((p) => p.id));
    if (!mounted) return;
    setState(() {
      if (replace) _likedIds.clear();
      _likedIds.addAll(liked);
    });
  }

  Future<void> _toggleLike(Post post) async {
    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        if (!_likedIds.remove(post.id)) _likedIds.add(post.id);
      });
      return;
    }
    if (_likePending.contains(post.id)) return;

    final current = _posts.firstWhere(
      (item) => item.id == post.id,
      orElse: () => post,
    );
    final wasLiked = _likedIds.contains(post.id);
    final beforeCount = current.likeCount;

    setState(() {
      _likePending.add(post.id);
      if (wasLiked) {
        _likedIds.remove(post.id);
      } else {
        _likedIds.add(post.id);
      }
      _setLikeCount(post.id, beforeCount + (wasLiked ? -1 : 1));
    });

    try {
      final result = await repository.toggleLike(post.id);
      if (!mounted) return;
      setState(() {
        if (result.liked) {
          _likedIds.add(post.id);
        } else {
          _likedIds.remove(post.id);
        }
        _setLikeCount(post.id, result.likeCount);
      });
    } on AuthRequiredException {
      if (!mounted) return;
      setState(() {
        if (wasLiked) {
          _likedIds.add(post.id);
        } else {
          _likedIds.remove(post.id);
        }
        _setLikeCount(post.id, beforeCount);
      });
      _showMessage('Sesi berakhir. Silakan masuk lagi.');
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasLiked) {
          _likedIds.add(post.id);
        } else {
          _likedIds.remove(post.id);
        }
        _setLikeCount(post.id, beforeCount);
      });
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _likePending.remove(post.id));
    }
  }

  void _setLikeCount(String id, int count) {
    final index = _posts.indexWhere((post) => post.id == id);
    if (index >= 0) _posts[index] = _posts[index].withLikeCount(count);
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
            setState(() {
              if (liked) {
                _likedIds.add(post.id);
              } else {
                _likedIds.remove(post.id);
              }
              _setLikeCount(post.id, likeCount);
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeHeader(
              onNotifications: () => _showMessage('Notifikasi segera hadir.'),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    if (_loading && _posts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary700),
      );
    }

    if (_posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadFirstPage(showLoading: false),
        color: AppColors.primary700,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 320,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _error == null
                            ? Icons.inbox_outlined
                            : Icons.cloud_off_rounded,
                        size: 44,
                        color: AppColors.inkMuted,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _error ?? 'Belum ada postingan.',
                        textAlign: TextAlign.center,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: _loadFirstPage,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadFirstPage(showLoading: false),
      color: AppColors.primary700,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.hero + AppSpacing.section + bottomInset,
        ),
        itemCount: _posts.length + (_loadingMore ? 1 : 0),
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpacing.lg),
        itemBuilder: (context, index) {
          if (index >= _posts.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: CircularProgressIndicator(color: AppColors.primary700),
              ),
            );
          }

          final post = _posts[index];
          return PostCard(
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
                _posts.removeWhere((item) => item.id == post.id);
                _likedIds.remove(post.id);
              }),
            ),
          );
        },
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onNotifications});

  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('Rangkul', style: AppTypography.brand),
            Positioned(
              right: 0,
              child: IconButton(
                onPressed: onNotifications,
                tooltip: 'Notifikasi',
                color: AppColors.ink,
                icon: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
