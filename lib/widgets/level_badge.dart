import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

enum BadgeLevel {
  bronze(25, 'Mulai Membantu', Color(0xFFB06A2C)),
  silver(50, 'Rajin Membantu', Color(0xFF7D8A9C)),
  gold(100, 'Teladan Membantu', Color(0xFFD99A06));

  const BadgeLevel(this.minimumLikes, this.title, this.color);

  final int minimumLikes;
  final String title;
  final Color color;

  int get number => index + 1;

  String localizedTitle(BuildContext context) => switch (this) {
    bronze => context.strings.bronzeBadge,
    silver => context.strings.silverBadge,
    gold => context.strings.goldBadge,
  };
}

/// Badge akumulasi like: 25 = level 1, 50 = level 2, 100 = level 3.
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.totalLikes, this.size = 20});

  final int totalLikes;
  final double size;

  @override
  Widget build(BuildContext context) {
    for (final level in BadgeLevel.values.reversed) {
      if (totalLikes >= level.minimumLikes) {
        return Tooltip(
          message: context.strings.badgeLevel(
            level.number.toString(),
            level.localizedTitle(context),
          ),
          child: _SparkleBadge(size: size, color: level.color),
        );
      }
    }
    return const SizedBox.shrink();
  }
}

class _SparkleBadge extends StatefulWidget {
  const _SparkleBadge({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<_SparkleBadge> createState() => _SparkleBadgeState();
}

class _SparkleBadgeState extends State<_SparkleBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
    value: 1,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 10,
      height: widget.size + 10,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: widget.size,
            color: widget.color,
          ),
          Positioned(top: 0, right: 0, child: _sparkle(0.5, 0.5)),
          Positioned(bottom: 1, left: 0, child: _sparkle(0.38, 0.2)),
        ],
      ),
    );
  }

  Widget _sparkle(double scale, double phase) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final value =
            (1 + math.cos(2 * math.pi * (_controller.value + phase))) / 2;
        return Opacity(
          opacity: 0.3 + value * 0.7,
          child: Transform.scale(
            scale: 0.6 + value * 0.6,
            child: Icon(
              Icons.auto_awesome,
              size: widget.size * scale,
              color: widget.color,
            ),
          ),
        );
      },
    );
  }
}
