import 'package:flutter/material.dart';

/// Badge akumulasi like: 25 = level 1, 50 = level 2, 100 = level 3.
///
/// Sparkle hanya beranimasi sekali saat muncul supaya tidak membuat
/// `pumpAndSettle` di test menggantung.
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.totalLikes, this.size = 20});

  final int totalLikes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final level = totalLikes >= 100
        ? 3
        : totalLikes >= 50
        ? 2
        : totalLikes >= 25
        ? 1
        : 0;
    if (level == 0) return const SizedBox.shrink();

    final color = switch (level) {
      1 => const Color(0xFFB06A2C), // bronze
      2 => const Color(0xFF7D8A9C), // silver
      _ => const Color(0xFFD99A06), // gold
    };
    final name = switch (level) {
      1 => 'Mulai Membantu',
      2 => 'Rajin Membantu',
      _ => 'Teladan Membantu',
    };

    return Tooltip(
      message: 'Level $level · $name',
      child: _SparkleBadge(size: size, color: color),
    );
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
  late final Animation<double> _twinkle = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.15, end: 1.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.2), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 0.2, end: 1.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.75), weight: 1),
  ]).animate(_controller);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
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
      animation: _twinkle,
      builder: (context, _) {
        final value = (_twinkle.value + phase) % 1;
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
