import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/living_blob.dart';

class OnboardingArt extends StatefulWidget {
  const OnboardingArt({super.key, required this.step});

  final OnboardingStep step;

  @override
  State<OnboardingArt> createState() => _OnboardingArtState();
}

class _OnboardingArtState extends State<OnboardingArt>
    with SingleTickerProviderStateMixin {
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final colors = Theme.of(context).colorScheme;
    final welcome = step == OnboardingStep.welcome;
    final appearance = step == OnboardingStep.appearance;
    final (tint, icon, blob) = switch (step) {
      OnboardingStep.welcome => (
        colors.primary,
        Icons.favorite_rounded,
        LivingBlobState.welcome,
      ),
      OnboardingStep.appearance => (
        AppColors.secondary600,
        Icons.palette_outlined,
        LivingBlobState.idle,
      ),
      _ => (
        colors.primary,
        Icons.location_on_outlined,
        LivingBlobState.exploration,
      ),
    };
    final size = welcome ? 264.0 : 172.0;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: AnimatedBuilder(
            animation: _float,
            builder: (context, _) {
              final wave = math.sin(_float.value * math.pi * 2);
              return CustomPaint(
                painter: _Doodles(
                  tint: tint,
                  ink: colors.onSurface,
                  accent: AppColors.secondary400,
                  progress: _float.value,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    LivingBlob(state: blob, size: size * 0.60, animate: true),
                    Align(
                      alignment: const Alignment(0.76, -0.55),
                      child: Transform.translate(
                        offset: Offset(0, wave * 3),
                        child: Transform.rotate(
                          angle: (appearance ? -0.15 : 0.18) + wave * 0.05,
                          child: _ArtSticker(
                            icon: icon,
                            color: tint,
                            background: colors.surface,
                            size: welcome ? 36 : 30,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ArtSticker extends StatelessWidget {
  const _ArtSticker({
    required this.icon,
    required this.color,
    required this.background,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: color.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

class _Doodles extends CustomPainter {
  const _Doodles({
    required this.tint,
    required this.ink,
    required this.accent,
    required this.progress,
  });

  final Color tint;
  final Color ink;
  final Color accent;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 180);
    final angle = progress * math.pi * 2;
    final wave = math.sin(angle);
    final counter = math.cos(angle);

    canvas.save();
    canvas.translate(3 * wave, 2.5 * counter);
    final backdrop = Path()
      ..moveTo(46 - 2 * wave, 49 + 2 * counter)
      ..cubicTo(
        73 + 3 * wave,
        10 - 3 * counter,
        120 - 2 * counter,
        12 + 2 * wave,
        160 + 2 * wave,
        29 - 2 * counter,
      )
      ..cubicTo(
        205 - 2 * counter,
        42 + 3 * wave,
        217 + 2 * wave,
        82 - 2 * counter,
        190 - 2 * wave,
        126 + 2 * counter,
      )
      ..cubicTo(
        167 + 3 * counter,
        158 - 2 * wave,
        110 - 2 * wave,
        166 + 2 * counter,
        71 + 2 * counter,
        145 - 2 * wave,
      )
      ..cubicTo(
        34 + 2 * wave,
        127 - 2 * counter,
        24 - 2 * counter,
        80 + 2 * wave,
        46 - 2 * wave,
        49 + 2 * counter,
      )
      ..close();
    canvas.drawPath(backdrop, Paint()..color = tint.withValues(alpha: 0.15));
    canvas.restore();

    final line = Paint()
      ..color = ink.withValues(alpha: 0.38 + 0.12 * (0.5 + 0.5 * wave))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(-2.5 * wave, -2 * counter);
    final orbit = Path()
      ..moveTo(20, 106)
      ..cubicTo(1, 149, 65, 167, 106, 164)
      ..moveTo(166, 22)
      ..cubicTo(221, 27, 233, 66, 221, 89);
    canvas.drawPath(orbit, line);
    canvas.drawCircle(const Offset(223, 119), 5, line);
    canvas.drawPath(
      Path()
        ..moveTo(30, 49)
        ..lineTo(19, 34)
        ..lineTo(13, 51)
        ..close(),
      line,
    );
    canvas.restore();

    final sparkle = Path()
      ..moveTo(54, 22)
      ..quadraticBezierTo(63, 22, 64, 12)
      ..quadraticBezierTo(65, 22, 74, 22)
      ..quadraticBezierTo(65, 23, 64, 32)
      ..quadraticBezierTo(63, 23, 54, 22);
    final accentPaint = Paint()..color = accent;
    canvas.save();
    canvas.translate(64, 22);
    canvas.scale(0.85 + 0.3 * (0.5 + 0.5 * counter));
    canvas.translate(-64, -22);
    canvas.drawPath(sparkle, accentPaint);
    canvas.restore();
    canvas.drawCircle(Offset(38 + 2 * wave, 142 + 2 * counter), 7, accentPaint);

    final dot = Paint()..color = tint.withValues(alpha: 0.58);
    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 3; column++) {
        canvas.drawCircle(
          Offset(
            174 + column * 7,
            146 + row * 7 + math.sin(angle + column) * 1.5,
          ),
          1.5,
          dot,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Doodles oldDelegate) =>
      tint != oldDelegate.tint ||
      ink != oldDelegate.ink ||
      accent != oldDelegate.accent ||
      progress != oldDelegate.progress;
}
