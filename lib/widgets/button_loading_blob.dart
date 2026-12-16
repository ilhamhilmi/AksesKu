import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class ButtonLoadingBlob extends StatefulWidget {
  const ButtonLoadingBlob({super.key, required this.label});

  final String label;

  @override
  State<ButtonLoadingBlob> createState() => _ButtonLoadingBlobState();
}

class _ButtonLoadingBlobState extends State<ButtonLoadingBlob>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _progress.stop();
    } else if (!_progress.isAnimating) {
      _progress.repeat();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: CustomPaint(
      size: const Size(28, 24),
      painter: _BlobPainter(
        MediaQuery.disableAnimationsOf(context)
            ? const AlwaysStoppedAnimation(0.22)
            : _progress,
        Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.progress, this.color) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = progress.value;
    const ease = Curves.easeInOut;
    final split = frame < 0.5
        ? const Interval(0.08, 0.32, curve: ease).transform(frame)
        : 1 - const Interval(0.68, 0.92, curve: ease).transform(frame);
    final turn = const Interval(0.32, 0.68, curve: ease).transform(frame);
    final distance = 7 * split;
    final radius = 6 - 1.5 * split;
    final paint = Paint()..color = color;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(turn * 2 * math.pi);
    if (distance < 5) {
      final shoulder = radius * 0.75;
      final pinch = shoulder * (2 * distance / 5 - 1);
      canvas.drawPath(
        Path()
          ..moveTo(-distance, -shoulder)
          ..quadraticBezierTo(0, pinch, distance, -shoulder)
          ..lineTo(distance, shoulder)
          ..quadraticBezierTo(0, -pinch, -distance, shoulder)
          ..close(),
        paint,
      );
    }
    canvas.drawCircle(Offset(-distance, 0), radius, paint);
    canvas.drawCircle(Offset(distance, 0), radius, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
