import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../core/map/map_tile_theme.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../../widgets/post_menu.dart';
import '../../widgets/skeleton.dart';
import '../detail/place_detail_page.dart';
import '../navigation/open_navigation.dart';
import '../profile/profile_page.dart';
import '../../l10n/l10n.dart';

/// Biru titik pengguna, sama dengan halaman Navigasi.
const _userBlue = Color(0xFF2563EB);

/// Peta seluruh layar: pin postingan per koordinat + lokasi pengguna.
class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    this.repository,
    this.active = true,
    this.refreshToken = 0,
    this.locationService,
  });

  final PlaceRepository? repository;

  /// Baru memuat data dan meminta izin lokasi saat tab ini dibuka.
  final bool active;
  final int refreshToken;

  /// Bisa diganti di test.
  final LocationService? locationService;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const _defaultCenter = LatLng(-6.2, 106.816666);

  /// Tinggi dock + jarak aman supaya kontrol tidak tertutup.
  static const _bottomReserve = 110.0;

  final _mapController = MapController();
  late final LocationService _location =
      widget.locationService ?? const GeolocatorLocationService();

  final _posts = <Post>[];
  final _likedIds = <String>{};
  final _likePending = <String>{};

  StreamSubscription<LocationFix>? _positionSub;
  LatLng? _user;
  bool _loading = false;
  bool _mapReady = false;
  bool _started = false;
  bool _fitted = false;
  String? _error;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    if (widget.active) _activate();
  }

  @override
  void didUpdateWidget(MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final becameActive = widget.active && !oldWidget.active;
    if (becameActive ||
        (widget.active && widget.refreshToken != oldWidget.refreshToken)) {
      _activate();
    } else if (!widget.active && oldWidget.active) {
      _positionSub?.cancel();
      _positionSub = null;
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  void _activate() {
    _started = true;
    _loadPosts();
    _startLocation();
  }

  Future<void> _startLocation() async {
    if (_positionSub != null) return;
    setState(() => _locationError = null);

    try {
      await _location.ensurePermission();
      if (!mounted || _positionSub != null) return;
      _positionSub = _location.watchPosition().listen(
        _onFix,
        onError: (Object error) {
          _positionSub?.cancel();
          _positionSub = null;
          if (!mounted) return;
          setState(() => _locationError = _locationMessage(error));
        },
        onDone: () => _positionSub = null,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _locationError = _locationMessage(error));
    }
  }

  void _onFix(LocationFix fix) {
    if (!mounted) return;
    final first = _user == null;
    final point = LatLng(fix.coordinate.latitude, fix.coordinate.longitude);

    setState(() {
      _user = point;
      _locationError = null;
    });
    if (first && _mapReady) _mapController.move(point, 15);
  }

  String _locationMessage(Object error) =>
      error is LocationException ? error.message : 'Lokasi tidak tersedia.';

  Future<void> _loadPosts() async {
    final repository = widget.repository;
    if (repository == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final posts = await repository.fetchFeed(limit: 200);
      final liked = await repository.fetchLikedPlaceIds(
        posts.map((post) => post.id),
      );
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(posts.where((post) => post.hasCoordinate));
        _likedIds
          ..clear()
          ..addAll(liked);
        _loading = false;
      });
      _fitPosts();
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  void _fitPosts() {
    final groups = _groups;
    if (_fitted || !_mapReady || _user != null || groups.isEmpty) return;

    _fitted = true;
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final group in groups) group.point],
        padding: const EdgeInsets.fromLTRB(48, 120, 48, 190),
        maxZoom: 15,
      ),
    );
  }

  List<_PinGroup> get _groups {
    final byPoint = <String, List<Post>>{};
    for (final post in _posts) {
      final latitude = post.latitude;
      final longitude = post.longitude;
      if (latitude == null || longitude == null) continue;
      byPoint.putIfAbsent(_pointKey(latitude, longitude), () => []).add(post);
    }

    return [
      for (final posts in byPoint.values)
        _PinGroup(
          point: LatLng(posts.first.latitude!, posts.first.longitude!),
          posts: posts,
        ),
    ];
  }

  String _pointKey(double latitude, double longitude) =>
      '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';

  void _locate() {
    final user = _user;
    if (user != null) {
      _mapController.move(user, 16);
      return;
    }
    _startLocation();
  }

  Post? _postById(String id) {
    for (final post in _posts) {
      if (post.id == id) return post;
    }
    return null;
  }

  Future<void> _toggleLike(Post post) async {
    final repository = widget.repository;
    if (repository == null || _likePending.contains(post.id)) return;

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
      final result = await repository.toggleLike(post.id);
      if (!mounted) return;
      setState(() {
        if (result.liked) {
          _likedIds.add(post.id);
        } else {
          _likedIds.remove(post.id);
        }
        final current = _posts.indexWhere((item) => item.id == post.id);
        if (current >= 0) {
          _posts[current] = _posts[current].withLikeCount(result.likeCount);
        }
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

  Future<void> _openGroup(_PinGroup group) async {
    final ids = [for (final post in group.posts) post.id];
    final pageContext = context;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.strings.closePost,
      barrierColor: Theme.of(context).colorScheme.onSurface
          .withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final posts = [for (final id in ids) ?_postById(id)];

            return _PostGroupPopup(
              repository: widget.repository,
              posts: posts,
              likedIds: _likedIds,
              onClose: () => Navigator.of(dialogContext).pop(),
              onLike: (post) {
                _toggleLike(post).whenComplete(() {
                  if (dialogContext.mounted) setDialogState(() {});
                });
                setDialogState(() {});
              },
              onDetail: (post) {
                Navigator.of(dialogContext).pop();
                _openDetail(post);
              },
              onNavigate: (post) {
                Navigator.of(dialogContext).pop();
                openNavigationForPost(pageContext, post);
              },
              onMenu: (post) => showPostMenu(
                pageContext,
                post: post,
                repository: widget.repository,
                onDeleted: () {
                  if (!mounted) return;
                  setState(() {
                    _posts.removeWhere((item) => item.id == post.id);
                    _likedIds.remove(post.id);
                  });
                  if (!dialogContext.mounted) return;
                  ids.remove(post.id);
                  if (ids.isEmpty) {
                    Navigator.of(dialogContext).pop();
                  } else {
                    setDialogState(() {});
                  }
                },
              ),
            );
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final scale = Tween<double>(begin: 0.88, end: 1).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
      );
    }

    final top = MediaQuery.paddingOf(context).top + AppSpacing.sm;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
            initialCenter: _defaultCenter,
            initialZoom: 12,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _mapReady = true;
              final user = _user;
              if (user != null) {
                _mapController.move(user, 15);
              } else {
                _fitPosts();
              }
            },
          ),
          children: [
            TileLayer(
              tileBuilder: themedMapTile,
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.hci_flutter',
              maxNativeZoom: 19,
            ),
            MarkerLayer(
              markers: [
                for (final group in _groups)
                  Marker(
                    key: ValueKey(
                      'map-pin-${_pointKey(group.point.latitude, group.point.longitude)}',
                    ),
                    point: group.point,
                    width: 48,
                    height: 48,
                    child: Semantics(
                      button: true,
                      label: group.posts.length == 1
                          ? context.strings.mapPost(
                              (group.posts.first.placeName).toString(),
                            )
                          : context.strings.mapCluster(
                              (group.posts.length).toString(),
                              (group.posts.first.placeName).toString(),
                            ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openGroup(group),
                        child: _PostPin(
                          category: group.posts.first.category,
                          count: group.posts.length,
                        ),
                      ),
                    ),
                  ),
                if (_user != null)
                  Marker(
                    point: _user!,
                    width: 40,
                    height: 40,
                    child: const _UserDot(),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          top: top,
          left: AppSpacing.md,
          right: AppSpacing.md,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          '© OpenStreetMap',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 11,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (_loading)
                      SkeletonBlock(
                        width: 130,
                        height: 32,
                        label: context.strings.loadingPlaces,
                      ),
                    if (_error != null)
                      _MapPill(
                        text: context.localizeMessage(_error!),
                        onRetry: _loadPosts,
                      ),
                    if (_locationError != null)
                      _MapPill(
                        text: context.localizeMessage(_locationError!),
                        onRetry: _startLocation,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filledTonal(
                onPressed: _locate,
                tooltip: context.strings.myLocation,
                icon: const Icon(Icons.my_location_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PinGroup {
  const _PinGroup({required this.point, required this.posts});

  final LatLng point;
  final List<Post> posts;
}

class _PostGroupPopup extends StatelessWidget {
  const _PostGroupPopup({
    required this.repository,
    required this.posts,
    required this.likedIds,
    required this.onClose,
    required this.onLike,
    required this.onDetail,
    required this.onNavigate,
    required this.onMenu,
  });

  final List<Post> posts;
  final PlaceRepository? repository;
  final Set<String> likedIds;
  final VoidCallback onClose;
  final void Function(Post post) onLike;
  final void Function(Post post) onDetail;
  final void Function(Post post) onNavigate;
  final void Function(Post post) onMenu;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) return const SizedBox.shrink();

    final post = posts.first;
    final bottom =
        MediaQuery.paddingOf(context).bottom + _MapPageState._bottomReserve;
    final top = MediaQuery.paddingOf(context).top + AppSpacing.sm;
    final width = math.min(
      420.0,
      MediaQuery.sizeOf(context).width - AppSpacing.page * 2,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        top,
        AppSpacing.page,
        bottom,
      ),
      child: Stack(
        children: [
          Positioned(
            top: 56,
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: width,
                  child: PostCard(
                    onProfile: profileLink(context, repository, post.posterId),
                    post: post,
                    isLiked: likedIds.contains(post.id),
                    onLike: () => onLike(post),
                    onDetail: () => onDetail(post),
                    onNavigate: () => onNavigate(post),
                    onMenu: () => onMenu(post),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Material(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.55),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                key: const ValueKey('map-popup-close'),
                onPressed: onClose,
                tooltip: context.strings.close,
                icon: const Icon(Icons.close_rounded, color: AppColors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPill extends StatelessWidget {
  const _MapPill({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.xs,
          top: AppSpacing.xxs,
          bottom: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          boxShadow: AppShadows.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(text, style: Theme.of(context).textTheme.bodySmall),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: Text(context.strings.retry),
              ),
          ],
        ),
      ),
    );
  }
}

class _PostPin extends StatelessWidget {
  const _PostPin({required this.category, required this.count});

  final PlaceCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: category.strongColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(category.icon, color: AppColors.white, size: 20),
          ),
        ),
        if (count > 1)
          Positioned(
            right: -4,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _userBlue.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: _userBlue,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x332563EB),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
