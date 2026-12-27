import 'package:material_ui/material_ui.dart';

import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_tokens.dart';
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
  const DockShell({super.key, this.placeRepository, this.locationService});

  final PlaceRepository? placeRepository;
  final LocationService? locationService;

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
      locationService: widget.locationService,
    ),
    1 => SearchPage(
      repository: widget.placeRepository,
      locationService: widget.locationService,
    ),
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
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.page,
          right: AppSpacing.page,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Material(
              color: scheme.surface,
              shape: StadiumBorder(
                side: BorderSide(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    spacing: AppSpacing.xs,
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(child: _buildDockItem(_items[i], i)),
                    ],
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
    final dark = scheme.brightness == Brightness.dark;
    final (background, foreground) = switch ((isSelected, dark)) {
      (false, _) => (Colors.transparent, scheme.onSurfaceVariant),
      (true, true) => (scheme.primaryContainer, scheme.onPrimaryContainer),
      (true, false) => (scheme.primary, scheme.onPrimary),
    };
    const shape = StadiumBorder();

    return Semantics(
      key: ValueKey('dock-item-$index'),
      button: true,
      selected: isSelected,
      label: switch (index) {
        0 => context.strings.homeTab,
        1 => context.strings.searchTab,
        2 => context.strings.createTab,
        3 => context.strings.mapTab,
        _ => context.strings.profile,
      },
      child: Ink(
        decoration: ShapeDecoration(color: background, shape: shape),
        child: InkWell(
          customBorder: shape,
          onTap: () => _select(index),
          child: Center(
            child: AnimatedScale(
              scale: isSelected ? 1.0 : 0.88,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.base,
              curve: Curves.easeOutCubic,
              child: Icon(
                isSelected ? item.activeIcon : item.icon,
                size: 26,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
