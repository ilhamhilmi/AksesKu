import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../core/config/browse_location.dart';
import '../../core/data/place_repository.dart';
import '../../core/location/browse_feed_filter.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../../widgets/post_menu.dart';
import '../../widgets/skeleton.dart';
import 'feed_refresh_indicator.dart';
import '../detail/place_detail_page.dart';
import '../help/help_center_page.dart';
import '../navigation/open_navigation.dart';
import '../profile/profile_page.dart';
import '../notifications/notifications_page.dart';
import '../onboarding/browse_location_sheet.dart';
import '../../l10n/l10n.dart';

/// Beranda: timeline postingan orang lain dari Supabase.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.repository,
    this.refreshToken = 0,
    this.locationService,
  });

  final PlaceRepository? repository;

  /// Berubah saat ada postingan baru; memicu muat ulang feed.
  final int refreshToken;

  /// Bisa diganti di test.
  final LocationService? locationService;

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
  bool _locationUnavailable = false;
  int _unreadNotifications = 0;
  int _feedRequestId = 0;
  StreamSubscription<void>? _notificationSub;
  BrowseLocation _browseLocation = const BrowseLocation.everywhere();
  BrowseFeedFilter _feedFilter = const BrowseFeedFilter();
  bool _browseLocationReady = false;
  late final LocationService _locationService =
      widget.locationService ?? const GeolocatorLocationService();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadUnread();
    _notificationSub = widget.repository?.watchNotifications().listen(
      (_) => _loadUnread(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final location =
        AppPreferences.of(context)?.browseLocation ??
        const BrowseLocation.everywhere();
    if (_browseLocationReady && location == _browseLocation) return;
    final first = !_browseLocationReady;
    _browseLocationReady = true;
    _browseLocation = location;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _browseLocation != location) return;
      if (!first) {
        _feedRequestId++;
        setState(() {
          _posts.clear();
          _likedIds.clear();
          _hasMore = true;
          _error = null;
          _locationUnavailable = false;
          _loading = true;
          _loadingMore = false;
        });
        _loadFirstPage(showLoading: false);
      } else {
        _loadFirstPage();
      }
    });
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken == oldWidget.refreshToken) return;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _loadFirstPage(showLoading: false);
    _loadUnread();
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage({bool showLoading = true}) async {
    final requestId = ++_feedRequestId;
    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'Database belum dikonfigurasi.';
      });
      return;
    }

    if (showLoading) setState(() => _loading = true);
    final filter = await resolveBrowseFeedFilter(
      _browseLocation,
      _locationService,
    );
    if (!mounted || requestId != _feedRequestId) return;
    if (filter == null) {
      setState(() {
        _feedFilter = const BrowseFeedFilter();
        _locationUnavailable = true;
        _posts.clear();
        _likedIds.clear();
        _hasMore = false;
        _error = null;
        _loading = false;
        _loadingMore = false;
      });
      return;
    }

    try {
      final posts = await repository.fetchFeed(
        limit: _pageSize,
        latitude: filter.latitude,
        longitude: filter.longitude,
        radiusKm: filter.radiusKm,
        areaCode: filter.areaCode,
      );
      if (!mounted || requestId != _feedRequestId) return;
      setState(() {
        _feedFilter = filter;
        _locationUnavailable = false;
        _posts
          ..clear()
          ..addAll(posts);
        _hasMore = posts.length == _pageSize;
        _error = null;
        _loading = false;
      });
      await _syncLikedIds(posts, replace: true);
    } on PlaceDataException catch (error) {
      if (!mounted || requestId != _feedRequestId) return;
      setState(() => _loading = false);
      if (_posts.isEmpty) {
        setState(() => _error = error.message);
      } else {
        _showMessage(context.localizeMessage(error.message));
      }
    }
  }

  Future<void> _loadUnread() async {
    final repository = widget.repository;
    if (repository == null || repository.currentUser == null) return;

    try {
      final count = await repository.fetchUnreadNotificationCount();
      if (!mounted) return;
      setState(() => _unreadNotifications = count);
    } catch (_) {
      // Badge lonceng opsional: biarkan angka terakhir kalau gagal.
    }
  }

  Future<void> _refresh() async {
    await _loadFirstPage(showLoading: false);
    await _loadUnread();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsPage(repository: widget.repository),
      ),
    );
    if (mounted) await _loadUnread();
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

    final requestId = _feedRequestId;
    final filter = _feedFilter;
    setState(() => _loadingMore = true);
    try {
      final posts = await repository.fetchFeed(
        limit: _pageSize,
        offset: _posts.length,
        latitude: filter.latitude,
        longitude: filter.longitude,
        radiusKm: filter.radiusKm,
        areaCode: filter.areaCode,
      );
      if (!mounted || requestId != _feedRequestId) return;
      setState(() {
        _posts.addAll(posts);
        _hasMore = posts.length == _pageSize;
        _loadingMore = false;
      });
      await _syncLikedIds(posts);
    } on PlaceDataException catch (error) {
      if (!mounted || requestId != _feedRequestId) return;
      setState(() => _loadingMore = false);
      _showMessage(context.localizeMessage(error.message));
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
      _showMessage(context.strings.sessionExpired);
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
      _showMessage(context.localizeMessage(error.message));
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
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeHeader(
              onNotifications: _openNotifications,
              unreadCount: _unreadNotifications,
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
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: const [
          PostSkeleton(),
          SizedBox(height: AppSpacing.lg),
          PostSkeleton(label: ''),
        ],
      );
    }

    return FeedRefreshIndicator(
      onRefresh: _refresh,
      child: _buildFeed(bottomInset),
    );
  }

  Widget _buildFeed(double bottomInset) {
    if (_posts.isEmpty) {
      final strings = context.strings;
      final showBrowseEmpty =
          _error == null && (_locationUnavailable || _feedFilter.isFiltered);
      final nearbyRadius =
          _browseLocation.radiusKm ?? _feedFilter.radiusKm?.round() ?? 0;
      final areaName = _browseLocation.areaName ?? _feedFilter.areaCode ?? '';
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: showBrowseEmpty
                    ? BrowseLocationEmptyState(
                        icon: _locationUnavailable
                            ? Icons.location_off_rounded
                            : Icons.location_searching_rounded,
                        message: _locationUnavailable
                            ? strings.browseLocationUnavailable
                            : _feedFilter.radiusKm != null
                            ? strings.noPostsNearby(nearbyRadius)
                            : strings.noPostsInArea(areaName),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _error == null
                                ? Icons.inbox_outlined
                                : Icons.cloud_off_rounded,
                            size: 44,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _error == null
                                ? strings.noPosts
                                : context.localizeMessage(_error!),
                            textAlign: TextAlign.center,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: _loadFirstPage,
                              child: Text(strings.retry),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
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
          return PostSkeleton(label: context.strings.loadingMorePosts);
        }

        final post = _posts[index];
        return PostCard(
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
              _posts.removeWhere((item) => item.id == post.id);
              _likedIds.remove(post.id);
            }),
          ),
        );
      },
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onNotifications, this.unreadCount = 0});

  final VoidCallback onNotifications;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final headerButtonStyle = IconButton.styleFrom(
      minimumSize: const Size.square(48),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              child: IconButton(
                style: headerButtonStyle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HelpCenterPage(),
                  ),
                ),
                tooltip: context.strings.helpCenter,
                color: Theme.of(context).colorScheme.onSurface,
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Akses',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const TextSpan(
                    text: 'Ku',
                    style: TextStyle(color: AppColors.brandAccent),
                  ),
                ],
              ),
              key: const ValueKey('brand-wordmark'),
              style: const TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 24,
                fontVariations: [FontVariation('wght', 600)],
              ),
              semanticsLabel: 'AksesKu',
            ),
            Positioned(
              right: 0,
              child: IconButton(
                style: headerButtonStyle,
                onPressed: onNotifications,
                tooltip: context.strings.notifications,
                color: Theme.of(context).colorScheme.onSurface,
                icon: Badge(
                  key: const ValueKey('notification-badge'),
                  isLabelVisible: unreadCount > 0,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
