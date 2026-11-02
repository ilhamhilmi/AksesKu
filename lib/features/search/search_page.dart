import 'package:flutter/material.dart';

import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';

/// Halaman pencarian tempat.
///
/// Untuk sekarang hanya UI: input belum terhubung ke data, dan tap kategori
/// masih menampilkan placeholder sampai halaman per kategori dibuat.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  bool get _canSearch => _queryController.text.trim().isNotEmpty;

  void _submit() {
    final query = _queryController.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    _showMessage('Mencari "$query"…');
  }

  // TODO: ganti dengan Navigator.push ke halaman kategori.
  void _openCategory(PlaceCategory category) {
    _showMessage('Membuka kategori ${category.label}…');
  }

  // TODO: ganti dengan Navigator.push ke hasil filter fasilitas.
  void _openFacility(Facility facility) {
    _showMessage('Membuka tempat dengan fasilitas ${facility.label}…');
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
            // Berhenti tepat di atas permukaan dock (92 + 18 - 14 tombol plus).
            AppSpacing.hero + AppSpacing.xxxl + bottomInset,
          ),
          children: [
            Text('Jelajahi', style: theme.textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.sm),
            const SizedBox(height: AppSpacing.xl),

            // Search bar + tombol.
            SizedBox(
              height: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) {
                        if (_canSearch) _submit();
                      },
                      style: theme.textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        hintText: 'Cari nama tempat...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: 56,
                    child: Tooltip(
                      message: 'Cari',
                      child: FilledButton(
                        key: const ValueKey('search-submit'),
                        onPressed: _canSearch ? _submit : null,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(56, 56),
                        ),
                        child: const Icon(Icons.search_rounded, size: 24),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),
            Text('Kategori tempat', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            const SizedBox(height: AppSpacing.lg),

            // 2 kolom x 8 kategori.
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: PlaceCategory.values.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                mainAxisExtent: 124,
              ),
              itemBuilder: (context, index) {
                final category = PlaceCategory.values[index];
                return _IdentityCard(
                  label: category.label,
                  icon: category.icon,
                  accent: category.strongColor,
                  semanticsLabel: 'Kategori ${category.label}',
                  onTap: () => _openCategory(category),
                );
              },
            ),

            const SizedBox(height: AppSpacing.md),
            Text('Kategori fasilitas', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pilih fasilitas untuk melihat tempat yang menyediakannya.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2 kolom, warna dan ikon sama dengan badge di kartu timeline.
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: Facility.values.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                mainAxisExtent: 124,
              ),
              itemBuilder: (context, index) {
                final facility = Facility.values[index];
                return _IdentityCard(
                  label: facility.label,
                  icon: facility.icon,
                  accent: facility.strongColor,
                  semanticsLabel: 'Fasilitas ${facility.label}',
                  onTap: () => _openFacility(facility),
                );
              },
            ),
          ],
        ),
      ),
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
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  const Spacer(),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.inkInverse,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
