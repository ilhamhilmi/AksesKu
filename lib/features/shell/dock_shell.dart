import 'dart:ui'; // ImageFilter untuk blur kaca di dock.

import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../l10n/l10n.dart';
import '../create/create_page.dart';
import '../home/home_page.dart';
import '../map/map_page.dart';
import '../profile/profile_page.dart';
import '../search/search_page.dart';

class _DockItem {
  const _DockItem({required this.icon, required this.activeIcon});

  final IconData icon;
  final IconData activeIcon;
}

/// Kerangka aplikasi: halaman aktif + dock yang selalu terlihat.
///
/// Tab yang belum punya halaman masih berupa canvas kosong.
class DockShell extends StatefulWidget {
  const DockShell({super.key, this.placeRepository});

  final PlaceRepository? placeRepository;

  @override
  State<DockShell> createState() => _DockShellState();
}

class _DockShellState extends State<DockShell> {
  static const List<_DockItem> _items = [
    _DockItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
    _DockItem(icon: Icons.search_rounded, activeIcon: Icons.search_rounded),
    _DockItem(icon: Icons.add_rounded, activeIcon: Icons.add_rounded),
    _DockItem(icon: Icons.map_outlined, activeIcon: Icons.map_rounded),
    _DockItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  int _selectedIndex = 0;

  /// Dinaikkan setelah posting supaya Beranda dan Profil memuat ulang.
  int _feedVersion = 0;

  void _select(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  void _onPosted() {
    setState(() {
      _feedVersion++;
      _selectedIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Biar konten halaman tembus sampai ke belakang dock.
      extendBody: true,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (var i = 0; i < _items.length; i++)
            TickerMode(enabled: i == _selectedIndex, child: _buildPage(i)),
        ],
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : _buildDock(),
    );
  }

  Widget _buildPage(int index) => switch (index) {
    0 => HomePage(
      repository: widget.placeRepository,
      refreshToken: _feedVersion,
    ),
    1 => SearchPage(repository: widget.placeRepository),
    2 => CreatePage(
      active: _selectedIndex == 2,
      repository: widget.placeRepository,
      onPosted: _onPosted,
    ),
    3 => MapPage(
      repository: widget.placeRepository,
      active: _selectedIndex == 3,
      refreshToken: _feedVersion,
    ),
    _ => ProfilePage(
      repository: widget.placeRepository,
      refreshToken: _feedVersion,
      onEdited: () => setState(() => _feedVersion++),
    ),
  };

  Widget _buildDock() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SizedBox(
              // 78 tinggi dock + 14 ruang biar tombol plus naik ke atas.
              height: 92,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildDockSurface(),
                  ),
                  Positioned(
                    left: 9,
                    right: 9,
                    bottom: 9,
                    height: 60,
                    child: _buildDockItems(),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(child: _buildPlusButton()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockSurface() {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return Container(
      height: 78,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.4),
                  blurRadius: 40,
                  offset: const Offset(0, 18),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          enabled: !dark,
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: dark
                  ? scheme.surface
                  : AppColors.surfaceInverse.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: dark
                    ? scheme.outlineVariant
                    : AppColors.inkInverse.withValues(alpha: 0.16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockItems() {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / _items.length;

        return Stack(
          children: [
            // Latar pilihan meluncur mengikuti item aktif.
            // Disembunyikan saat "+" aktif karena tombol plus sudah jadi
            // indikator aktifnya sendiri.
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              left: slotWidth * _selectedIndex,
              top: 0,
              bottom: 0,
              width: slotWidth,
              child: AnimatedOpacity(
                opacity: _selectedIndex == 2 ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.brightness == Brightness.dark
                          ? scheme.primaryContainer
                          : AppColors.inkInverse,
                      borderRadius: BorderRadius.circular(23),
                    ),
                  ),
                ),
              ),
            ),

            Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: i == 2
                        ? GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _select(2),
                            child: const SizedBox.expand(),
                          )
                        : _buildDockItem(_items[i], i),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  // Tombol tengah: lebih besar, punya border sendiri, dan naik sedikit
  // di atas dock biar jadi fokus utama.
  Widget _buildPlusButton() {
    final isSelected = _selectedIndex == 2;
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;

    return Semantics(
      key: const ValueKey('dock-item-2'),
      button: true,
      selected: isSelected,
      label: context.strings.createTab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(2),
        child: AnimatedScale(
          scale: isSelected ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dark ? scheme.surface : AppColors.surfaceInverse,
              border: Border.all(
                color: dark
                    ? scheme.outlineVariant
                    : AppColors.inkInverse.withValues(
                        alpha: isSelected ? 1 : 0.85,
                      ),
                width: isSelected ? 2 : 1.5,
              ),
              boxShadow: dark
                  ? null
                  : [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.4),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark
                    ? (isSelected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh)
                    : (isSelected
                          ? AppColors.inkInverse
                          : AppColors.primary800),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: animation, child: child),
                    );
                  },
                  child: Icon(
                    Icons.add_rounded,
                    key: ValueKey(isSelected),
                    size: 30,
                    color: dark
                        ? (isSelected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface)
                        : (isSelected
                              ? AppColors.primary900
                              : AppColors.inkInverse),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockItem(_DockItem item, int index) {
    final isSelected = _selectedIndex == index;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      key: ValueKey('dock-item-$index'),
      button: true,
      selected: isSelected,
      label: switch (index) {
        0 => context.strings.homeTab,
        1 => context.strings.searchTab,
        3 => context.strings.mapTab,
        _ => context.strings.profile,
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(index),
        child: Center(
          child: AnimatedScale(
            scale: isSelected ? 1.0 : 0.88,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                );
              },
              child: Icon(
                isSelected ? item.activeIcon : item.icon,
                key: ValueKey('$index-$isSelected'),
                size: 26,
                color: isSelected
                    ? (scheme.brightness == Brightness.dark
                          ? scheme.onPrimaryContainer
                          : AppColors.primary900)
                    : AppColors.inkInverse.withValues(alpha: 0.62),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
