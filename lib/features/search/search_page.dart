import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../core/config/browse_location.dart';
import '../../core/data/place_repository.dart';
import '../../core/location/browse_feed_filter.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/living_blob_hero.dart';
import '../../widgets/post_card.dart';
import '../../widgets/post_menu.dart';
import '../../widgets/skeleton.dart';
import '../detail/place_detail_page.dart';
import '../navigation/open_navigation.dart';
import '../onboarding/browse_location_sheet.dart';
import '../profile/profile_page.dart';
import '../../l10n/l10n.dart';

/// Jarak antar-section di halaman Cari.
const _sectionGap = AppSpacing.xl;

/// Jeda sebelum query dikirim, supaya tiap huruf tidak memicu request.
const _debounceDelay = Duration(milliseconds: 300);

/// Halaman pencarian tempat: pencarian langsung, filter, dan hasil dari Supabase.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.repository, this.locationService});

  final PlaceRepository? repository;

  /// Bisa diganti di test.
  final LocationService? locationService;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _queryController = TextEditingController();
  final _focusNode = FocusNode();
  final _likedIds = <String>{};
  final _likePending = <String>{};

  Timer? _debounce;

  /// Menandai request terakhir; respons lama diabaikan.
  int _requestId = 0;

  List<Post>? _results;
  bool _people = false;
  List<AuthUser> _users = [];
  final _selectedCategories = <PlaceCategory>{};
  final _selectedFacilities = <Facility>{};
  PostSort _sort = PostSort.newest;
  String? _error;
  bool _loading = false;
  bool _locationUnavailable = false;
  BrowseLocation _browseLocation = const BrowseLocation.everywhere();
  BrowseFeedFilter _searchFilter = const BrowseFeedFilter();
  bool _browseLocationReady = false;
  late final LocationService _locationService =
      widget.locationService ?? const GeolocatorLocationService();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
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
    if (first) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _browseLocation != location) return;
      if (!_hasFilter) return;
      setState(() {
        _results = null;
        _users = [];
        _locationUnavailable = false;
      });
      _runSearch();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    _queryController.dispose();
    super.dispose();
  }

  /// Mode cari aktif saat kolom fokus atau ada filter/query yang dipakai.
  bool get _searchMode => _focusNode.hasFocus || _hasFilter;

  bool get _hasQuery => _queryController.text.trim().isNotEmpty;

  bool get _hasFilter =>
      _hasQuery ||
      (!_people &&
          (_selectedCategories.isNotEmpty ||
              _selectedFacilities.isNotEmpty ||
              _sort != PostSort.newest));

  void _onFocusChanged() => setState(() {});

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _requestId++;
    if (_people) {
      _users = [];
      _loading = _hasQuery;
      _error = null;
      if (!_hasQuery) _people = false;
    }
    _debounce = Timer(_debounceDelay, _runSearch);
    setState(() {});
  }

  void _openCategory(PlaceCategory category) {
    _focusNode.unfocus();
    setState(() => _selectedCategories.add(category));
    _runSearch();
  }

  void _openFacility(Facility facility) {
    _focusNode.unfocus();
    setState(() => _selectedFacilities.add(facility));
    _runSearch();
  }

  Future<void> _pickCategories() async {
    final selection = await _pickMultiple<PlaceCategory>(
      title: context.strings.category,
      allLabel: context.strings.allCategories,
      options: PlaceCategory.values,
      labelOf: (category) => context.categoryLabel(category),
      selected: _selectedCategories,
    );
    if (selection == null || !mounted) return;
    setState(() {
      _selectedCategories
        ..clear()
        ..addAll(selection);
    });
    _runSearch();
  }

  Future<void> _pickFacilities() async {
    final selection = await _pickMultiple<Facility>(
      title: context.strings.facilities,
      allLabel: context.strings.allFacilities,
      options: Facility.values,
      labelOf: (facility) => context.facilityLabel(facility),
      selected: _selectedFacilities,
    );
    if (selection == null || !mounted) return;
    setState(() {
      _selectedFacilities
        ..clear()
        ..addAll(selection);
    });
    _runSearch();
  }

  Future<Set<T>?> _pickMultiple<T>({
    required String title,
    required String allLabel,
    required List<T> options,
    required String Function(T) labelOf,
    required Set<T> selected,
  }) {
    return showModalBottomSheet<Set<T>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (context) => _MultiSelectSheet<T>(
        title: title,
        allLabel: allLabel,
        options: options,
        labelOf: labelOf,
        selected: selected,
      ),
    );
  }

  void _setSort(PostSort? value) {
    if (value == null) return;
    setState(() => _sort = value);
    _runSearch();
  }

  void _exitSearch() {
    _debounce?.cancel();
    _requestId++;
    _focusNode.unfocus();
    _queryController.clear();
    setState(() {
      _selectedCategories.clear();
      _selectedFacilities.clear();
      _sort = PostSort.newest;
      _people = false;
      _results = null;
      _users = [];
      _error = null;
      _loading = false;
      _locationUnavailable = false;
      _searchFilter = const BrowseFeedFilter();
    });
  }

  Future<void> _runSearch() async {
    final requestId = ++_requestId;
    final query = _queryController.text.trim();
    if (!_hasFilter) {
      setState(() {
        _results = null;
        _error = null;
        _loading = false;
        _locationUnavailable = false;
        _searchFilter = const BrowseFeedFilter();
      });
      return;
    }

    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _results = null;
        _error = 'Database belum dikonfigurasi.';
        _loading = false;
      });
      return;
    }

    final people = _people;
    setState(() {
      _loading = true;
      _error = null;
    });

    if (!people) {
      final filter = await resolveBrowseFeedFilter(
        _browseLocation,
        _locationService,
      );
      if (!mounted || requestId != _requestId) return;
      if (filter == null) {
        setState(() {
          _results = const [];
          _searchFilter = const BrowseFeedFilter();
          _locationUnavailable = true;
          _error = null;
          _loading = false;
        });
        return;
      }
      _searchFilter = filter;
    }

    try {
      if (people) {
        final users = await repository.searchProfiles(query);
        if (!mounted || requestId != _requestId) return;
        setState(() {
          _users = users;
          _locationUnavailable = false;
          _searchFilter = const BrowseFeedFilter();
          _loading = false;
        });
        return;
      }
      final filter = _searchFilter;
      final posts = await repository.fetchFeed(
        categories: _selectedCategories,
        facilities: _selectedFacilities,
        query: query.isEmpty ? null : query,
        sort: _sort,
        latitude: filter.latitude,
        longitude: filter.longitude,
        radiusKm: filter.radiusKm,
        areaCode: filter.areaCode,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = posts;
        _locationUnavailable = false;
        _loading = false;
      });
      await _syncLikedIds(posts);
    } on PlaceDataException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = null;
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _syncLikedIds(Iterable<Post> posts) async {
    final repository = widget.repository;
    if (repository == null || posts.isEmpty) return;

    final liked = await repository.fetchLikedPlaceIds(posts.map((p) => p.id));
    if (!mounted) return;
    setState(() {
      _likedIds
        ..clear()
        ..addAll(liked);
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

    final results = _results ?? const <Post>[];
    final current = results.firstWhere(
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
      _rollbackLike(post.id, wasLiked, beforeCount);
      _showMessage(context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _rollbackLike(post.id, wasLiked, beforeCount);
      _showMessage(context.localizeMessage(error.message));
    } finally {
      if (mounted) setState(() => _likePending.remove(post.id));
    }
  }

  void _rollbackLike(String id, bool wasLiked, int count) {
    setState(() {
      if (wasLiked) {
        _likedIds.add(id);
      } else {
        _likedIds.remove(id);
      }
      _setLikeCount(id, count);
    });
  }

  void _setLikeCount(String id, int count) {
    final results = _results;
    if (results == null) return;
    final index = results.indexWhere((post) => post.id == id);
    if (index >= 0) results[index] = results[index].withLikeCount(count);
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
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            _searchMode ? AppSpacing.lg : AppSpacing.md,
            AppSpacing.page,
            // Section fasilitas sengaja dipepetkan; sebagian boleh tertiban dock.
            AppSpacing.xxxl + bottomInset,
          ),
          children: [
            if (_searchMode)
              const SizedBox.shrink()
            else
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: LivingBlobHero(
                  state: LivingBlobState.exploration,
                  amber: true,
                  title: context.strings.explore,
                  description: context.strings.exploreHeroDescription,
                  label: Text(
                    context.strings.exploreHeroLabel.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.secondary800,
                      fontSize: 10,
                      height: 1.2,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

            Row(
              children: [
                _searchMode
                    ? Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: IconButton(
                          onPressed: _exitSearch,
                          tooltip: context.strings.closeSearch,
                          color: Theme.of(context).colorScheme.onSurface,
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      )
                    : const SizedBox.shrink(),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: TextField(
                      controller: _queryController,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: (_) {
                        _debounce?.cancel();
                        _runSearch();
                      },
                      style: theme.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: _people
                            ? context.strings.searchPeopleHint
                            : context.strings.searchPlacesHint,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: _sectionGap),
            if (_hasQuery) ...[
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(context.strings.places),
                    icon: Icon(Icons.place_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(context.strings.people),
                    icon: Icon(Icons.person_outline),
                  ),
                ],
                selected: {_people},
                onSelectionChanged: (selection) {
                  _debounce?.cancel();
                  setState(() {
                    _people = selection.single;
                    _results = null;
                    _users = [];
                  });
                  _runSearch();
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_hasQuery && !_people) ...[
              _buildFilters(),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (_hasFilter) _buildResults() else _buildCategories(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _filterPill(
          tooltip: context.strings.category,
          text: _chipLabel(
            context.strings.category,
            _selectedCategories.length,
            [
              for (final category in _selectedCategories)
                context.categoryLabel(category),
            ],
          ),
          active: _selectedCategories.isNotEmpty,
          onTap: _pickCategories,
        ),
        _filterPill(
          tooltip: context.strings.facilities,
          text: _chipLabel(
            context.strings.facilities,
            _selectedFacilities.length,
            [
              for (final facility in _selectedFacilities)
                context.facilityLabel(facility),
            ],
          ),
          active: _selectedFacilities.isNotEmpty,
          onTap: _pickFacilities,
        ),
        PopupMenuButton<PostSort>(
          tooltip: context.strings.sort,
          onSelected: _setSort,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          elevation: 8,
          position: PopupMenuPosition.under,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sheet),
          ),
          itemBuilder: (context) => [
            for (final sort in PostSort.values)
              PopupMenuItem<PostSort>(
                value: sort,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: sort == _sort
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: Text(_sortLabel(context, sort))),
                  ],
                ),
              ),
          ],
          child: _pillBody(
            text: _sortLabel(context, _sort),
            active: _sort != PostSort.newest,
          ),
        ),
      ],
    );
  }

  /// Label chip: nama tunggal, jumlah, atau nama filter saat kosong.
  String _chipLabel(String label, int count, List<String> labels) =>
      switch (count) {
        0 => label,
        1 => labels.single,
        _ => '$count ${label.toLowerCase()}',
      };

  Widget _filterPill({
    required String tooltip,
    required String text,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$tooltip, $text',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Tooltip(
          message: tooltip,
          child: _pillBody(text: text, active: active),
        ),
      ),
    );
  }

  Widget _pillBody({required String text, required bool active}) {
    final scheme = Theme.of(context).colorScheme;
    final textColor = active ? scheme.onPrimary : scheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: active ? scheme.primary : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: active ? scheme.primary : scheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: textColor),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(Icons.expand_more_rounded, size: 18, color: textColor),
        ],
      ),
    );
  }

  Widget _buildCategories(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.strings.exploreByCategory,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        const SizedBox(height: AppSpacing.lg),

        // Kategori tempat + fasilitas digabung dalam satu grid. "Lainnya"
        // selalu menjadi kartu terakhir.
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - AppSpacing.md) / 2;

            Widget card({
              required String label,
              required IconData icon,
              required Color accent,
              required String semanticsLabel,
              required VoidCallback onTap,
            }) {
              return SizedBox(
                width: cardWidth,
                height: 124,
                child: _IdentityCard(
                  label: label,
                  icon: icon,
                  accent: accent,
                  semanticsLabel: semanticsLabel,
                  onTap: onTap,
                ),
              );
            }

            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final category in PlaceCategory.values)
                  if (category != PlaceCategory.lainnya)
                    card(
                      label: context.categoryLabel(category),
                      icon: category.icon,
                      accent: category.strongColor,
                      semanticsLabel: context.strings.categoryFilter(
                        context.categoryLabel(category),
                      ),
                      onTap: () => _openCategory(category),
                    ),
                for (final facility in Facility.values)
                  card(
                    label: context.facilityLabel(facility),
                    icon: facility.icon,
                    accent: facility.strongColor,
                    semanticsLabel: context.strings.facilityFilter(
                      context.facilityLabel(facility),
                    ),
                    onTap: () => _openFacility(facility),
                  ),
                card(
                  label: context.categoryLabel(PlaceCategory.lainnya),
                  icon: PlaceCategory.lainnya.icon,
                  accent: PlaceCategory.lainnya.strongColor,
                  semanticsLabel: context.strings.categoryFilter(
                    context.categoryLabel(PlaceCategory.lainnya),
                  ),
                  onTap: () => _openCategory(PlaceCategory.lainnya),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(context.localizeMessage(_error!), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton(
              onPressed: _runSearch,
              child: Text(context.strings.retry),
            ),
          ),
        ] else if (_loading && _results == null)
          _people
              ? SkeletonRows(label: context.strings.searchingPeople)
              : PostSkeleton(label: context.strings.searchingPlaces)
        else if (_people && _users.isNotEmpty)
          for (final user in _users)
            ListTile(
              leading: CircleAvatar(
                foregroundImage: user.avatarUrl?.isNotEmpty == true
                    ? NetworkImage(user.avatarUrl!)
                    : null,
                child: Text(user.name.characters.firstOrNull ?? '?'),
              ),
              title: Text(user.name),
              subtitle: Text('@${user.username}'),
              onTap: profileLink(context, widget.repository, user.id),
            )
        else if (_people || _results == null || _results!.isEmpty)
          if (!_people &&
              _results != null &&
              _results!.isEmpty &&
              (_locationUnavailable || _searchFilter.isFiltered))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: BrowseLocationEmptyState(
                icon: _locationUnavailable
                    ? Icons.location_off_rounded
                    : Icons.location_searching_rounded,
                message: _locationUnavailable
                    ? context.strings.browseLocationUnavailable
                    : _searchFilter.radiusKm != null
                    ? context.strings.noPostsNearby(
                        _browseLocation.radiusKm ??
                            _searchFilter.radiusKm!.round(),
                      )
                    : context.strings.noPostsInArea(
                        _browseLocation.areaName ?? _searchFilter.areaCode!,
                      ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Column(
                children: [
                  const LivingBlob(state: LivingBlobState.notFound),
                  const SizedBox(height: AppSpacing.sm),
                  Text(context.strings.noResults, textAlign: TextAlign.center),
                ],
              ),
            )
        else
          for (final post in _results!) ...[
            PostCard(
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
                  _results?.removeWhere((item) => item.id == post.id);
                  _likedIds.remove(post.id);
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
      ],
    );
  }
}

String _sortLabel(BuildContext context, PostSort sort) => switch (sort) {
  PostSort.newest => context.strings.newest,
  PostSort.oldest => context.strings.oldest,
  PostSort.mostHelpful => context.strings.mostHelpful,
};

/// Bottom sheet pilihan ganda. "Semua" berarti tanpa filter.
class _MultiSelectSheet<T> extends StatefulWidget {
  const _MultiSelectSheet({
    required this.title,
    required this.allLabel,
    required this.options,
    required this.labelOf,
    required this.selected,
  });

  final String title;
  final String allLabel;
  final List<T> options;
  final String Function(T) labelOf;
  final Set<T> selected;

  @override
  State<_MultiSelectSheet<T>> createState() => _MultiSelectSheetState<T>();
}

class _MultiSelectSheetState<T> extends State<_MultiSelectSheet<T>> {
  late final Set<T> _selected = {...widget.selected};

  void _toggle(T value) {
    setState(() {
      if (!_selected.remove(value)) _selected.add(value);
      // Memilih semua opsi sama saja dengan default: tanpa filter.
      if (_selected.length == widget.options.length) _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(widget.title, style: textTheme.titleLarge),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: context.strings.close,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _tile(
                      label: widget.allLabel,
                      checked: _selected.isEmpty,
                      onChanged: () => setState(_selected.clear),
                    ),
                    for (final option in widget.options)
                      _tile(
                        label: widget.labelOf(option),
                        checked: _selected.contains(option),
                        onChanged: () => _toggle(option),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_selected),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
              ),
              child: Text(context.strings.apply),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required String label,
    required bool checked,
    required VoidCallback onChanged,
  }) {
    return CheckboxListTile(
      value: checked,
      onChanged: (_) => onChanged(),
      title: Text(label),
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: Theme.of(context).colorScheme.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      dense: true,
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.label,
    required this.icon,
    required this.accent,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Gradient tipis: sedikit lebih terang di kiri atas, lebih pekat di
    // kanan bawah, supaya kartu tidak terlihat flat.
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(accent, AppColors.white, 0.12)!,
        accent,
        Color.lerp(accent, Theme.of(context).colorScheme.onSurface, 0.16)!,
      ],
      stops: const [0, 0.55, 1],
    );

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.14)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: AppColors.white.withValues(alpha: 0.12),
            highlightColor: AppColors.white.withValues(alpha: 0.06),
            child: Stack(
              children: [
                // Watermark ikon: menempel di kanan bawah, sebagian terpotong
                // tepi kartu supaya menyatu dengan gradient.
                Positioned(
                  right: -10,
                  bottom: -30,
                  child: Icon(
                    icon,
                    size: 120,
                    color: Color.lerp(
                      accent,
                      Theme.of(context).colorScheme.onSurface,
                      0.55,
                    )!.withValues(alpha: 0.38),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.inkInverse,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
