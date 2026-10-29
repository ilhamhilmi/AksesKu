import 'dart:ui'; // Buat efek blur kaca di dock (ImageFilter)

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080808),
      ),
      home: const MonochromeDockPage(),
    );
  }
}

// Data tiap item dock biar gampang diatur dan rapi.
class _DockItem {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.subtitle,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String subtitle;
}

class MonochromeDockPage extends StatefulWidget {
  const MonochromeDockPage({super.key});

  @override
  State<MonochromeDockPage> createState() => _MonochromeDockPageState();
}

class _MonochromeDockPageState extends State<MonochromeDockPage> {
  static const List<_DockItem> _items = [
    _DockItem(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      subtitle: 'Everything that matters, right where you left it.',
    ),
    _DockItem(
      label: 'Search',
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
      subtitle: 'Find people, places, and ideas in seconds.',
    ),
    _DockItem(
      label: 'Create',
      icon: Icons.add_rounded,
      activeIcon: Icons.add_rounded,
      subtitle: 'A blank canvas for your next big idea.',
    ),
    _DockItem(
      label: 'Maps',
      icon: Icons.map_outlined,
      activeIcon: Icons.map_rounded,
      subtitle: 'See the world around you, one pin at a time.',
    ),
    _DockItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      subtitle: 'Your space, your story, your identity.',
    ),
  ];

  int _selectedIndex = 0;

  void _select(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Biar konten halaman tembus sampai ke belakang dock.
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.05),
            end: Offset.zero,
          ).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: _buildPage(_selectedIndex),
      ),
      bottomNavigationBar: _buildDock(),
    );
  }

  Widget _buildPage(int index) {
    final item = _items[index];

    return SizedBox.expand(
      key: ValueKey(index),
      child: ClipRect(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.65, -0.9),
              radius: 1.7,
              colors: [Color(0xFF232323), Color(0xFF101010), Color(0xFF070707)],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ornamen lingkaran tipis, tetap monochrome.
              Positioned(top: -160, right: -110, child: _buildRing(380)),
              Positioned(bottom: 80, left: -170, child: _buildRing(320)),

              // Angka besar sebagai aksen di belakang konten.
              Positioned(
                right: -18,
                bottom: 90,
                child: IgnorePointer(
                  child: Text(
                    '0${index + 1}',
                    style: TextStyle(
                      fontSize: 210,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -12,
                      color: Colors.white.withValues(alpha: 0.035),
                    ),
                  ),
                ),
              ),

              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 20, 28, 140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header kecil.
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'MONO / DOCK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 3,
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '0${index + 1} / 05',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 2,
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Judul halaman = nama item dock yang aktif.
                      Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 64,
                          height: 0.95,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -2.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: 48,
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text(
                          item.subtitle,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.55,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ),

                      const Spacer(flex: 2),

                      Text(
                        'TAP THE DOCK TO EXPLORE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.4,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRing(double size) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildDock() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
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
    return Container(
      height: 78,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF111111).withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockItems() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / _items.length;

        return Stack(
          children: [
            // Pill putih polos tanpa glow, meluncur mengikuti item aktif.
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
                      color: Colors.white,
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

    return Semantics(
      button: true,
      selected: isSelected,
      label: _items[2].label,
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
              color: const Color(0xFF0A0A0A),
              border: Border.all(
                color: Colors.white.withValues(alpha: isSelected ? 1 : 0.85),
                width: isSelected ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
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
                color: isSelected ? Colors.white : const Color(0xFF161616),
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
                    color: isSelected ? Colors.black : Colors.white,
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

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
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
                    ? Colors.black
                    : Colors.white.withValues(alpha: 0.62),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
