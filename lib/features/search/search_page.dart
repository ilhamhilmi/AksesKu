import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../detail/place_detail_page.dart';

/// Jarak antar-section di halaman Cari.
const _sectionGap = AppSpacing.xl;

/// Halaman pencarian tempat: pencarian, kategori, dan hasil dari Supabase.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.repository});

  final PlaceRepository? repository;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _queryController = TextEditingController();
  final _likedIds = <String>{};

  List<Post>? _results;
  String _activeLabel = '';
  String? _error;
  bool _loading = false;
  Future<void> Function()? _retry;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _submit() {
    final query = _queryController.text.trim();
    if (query.isEmpty) return;
    _search(query: query);
  }

  void _openCategory(PlaceCategory category) {
    _search(category: category);
  }

  void _openFacility(Facility facility) {
    _search(facility: facility);
  }

  Future<void> _search({
    PlaceCategory? category,
    Facility? facility,
    String? query,
  }) async {
    final label = query != null
        ? 'Pencarian "$query"'
        : category != null
        ? 'Kategori ${category.label}'
        : 'Fasilitas ${facility!.label}';

    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _activeLabel = label;
        _results = null;
        _error = 'Database belum dikonfigurasi.';
        _loading = false;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    _retry = () =>
        _search(category: category, facility: facility, query: query);
    setState(() {
      _activeLabel = label;
      _results = null;
      _error = null;
      _loading = true;
    });

    try {
      final posts = await repository.fetchFeed(
        category: category,
        facility: facility,
        query: query,
      );
      if (!mounted) return;
      setState(() {
        _results = posts;
        _loading = false;
      });
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  void _clearResults() {
    setState(() {
      _activeLabel = '';
      _results = null;
      _error = null;
      _loading = false;
    });
  }

  void _toggleLike(String id) {
    setState(() {
      if (!_likedIds.remove(id)) _likedIds.add(id);
    });
  }

  void _openDetail(Post post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailPage(
          post: post,
          repository: widget.repository,
          initiallyLiked: _likedIds.contains(post.id),
          onLikeChanged: (liked) {
            setState(() {
              if (liked) {
                _likedIds.add(post.id);
              } else {
                _likedIds.remove(post.id);
              }
            });
          },
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            // Section fasilitas sengaja dipepetkan; sebagian boleh tertiban dock.
            AppSpacing.xxxl + bottomInset,
          ),
          children: [
            Text('Jelajahi', style: theme.textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.sm),
            const SizedBox(height: AppSpacing.xl),

            // Search bar penuh; ikon di dalam hanya dekorasi seperti hint.
            SizedBox(
              height: 56,
              child: TextField(
                controller: _queryController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                style: theme.textTheme.bodyMedium,
                decoration: const InputDecoration(
                  hintText: 'Cari nama tempat...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.inkMuted,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                ),
              ),
            ),

            const SizedBox(height: _sectionGap),
            if (_activeLabel.isNotEmpty)
              _buildResults(theme)
            else
              _buildCategories(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Kategori', style: theme.textTheme.titleLarge),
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
                      label: category.label,
                      icon: category.icon,
                      accent: category.strongColor,
                      semanticsLabel: 'Kategori ${category.label}',
                      onTap: () => _openCategory(category),
                    ),
                for (final facility in Facility.values)
                  card(
                    label: facility.label,
                    icon: facility.icon,
                    accent: facility.strongColor,
                    semanticsLabel: 'Fasilitas ${facility.label}',
                    onTap: () => _openFacility(facility),
                  ),
                card(
                  label: PlaceCategory.lainnya.label,
                  icon: PlaceCategory.lainnya.icon,
                  accent: PlaceCategory.lainnya.strongColor,
                  semanticsLabel: 'Kategori ${PlaceCategory.lainnya.label}',
                  onTap: () => _openCategory(PlaceCategory.lainnya),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildResults(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hasil $_activeLabel',
                style: theme.textTheme.titleLarge,
              ),
            ),
            TextButton(onPressed: _clearResults, child: const Text('Tutup')),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(color: AppColors.primary700),
            ),
          )
        else if (_error != null) ...[
          Text(_error!, textAlign: TextAlign.center),
          if (_retry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () => _retry?.call(),
                child: const Text('Coba lagi'),
              ),
            ),
          ],
        ] else if (_results == null || _results!.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text('Tidak ada hasil.', textAlign: TextAlign.center),
          )
        else
          for (final post in _results!) ...[
            PostCard(
              post: post,
              isLiked: _likedIds.contains(post.id),
              onLike: () => _toggleLike(post.id),
              onDetail: () => _openDetail(post),
              onNavigate: () => _showMessage('Navigasi ke ${post.placeName}…'),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
      ],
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
        Color.lerp(accent, AppColors.ink, 0.16)!,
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
                      AppColors.ink,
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
