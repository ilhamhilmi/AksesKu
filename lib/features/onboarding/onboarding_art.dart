import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/living_blob.dart';

class OnboardingArt extends StatelessWidget {
  const OnboardingArt({super.key, required this.step});

  final OnboardingStep step;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final welcome = step == OnboardingStep.welcome;
    final appearance = step == OnboardingStep.appearance;
    final (tint, icon) = switch (step) {
      OnboardingStep.welcome => (colors.primary, Icons.favorite_rounded),
      OnboardingStep.appearance => (
        AppColors.secondary600,
        Icons.palette_outlined,
      ),
      _ => (colors.primary, Icons.location_on_outlined),
    };
    final size = welcome ? 264.0 : 172.0;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: CustomPaint(
            painter: _Doodles(
              tint: tint,
              ink: colors.onSurface,
              accent: AppColors.secondary400,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (appearance)
                  Transform.rotate(
                    angle: -0.15,
                    child: _ArtSticker(
                      icon: icon,
                      color: tint,
                      background: colors.surface,
                      size: 58,
                    ),
                  )
                else
                  LivingBlob(
                    state: welcome
                        ? LivingBlobState.welcome
                        : LivingBlobState.exploration,
                    size: size * 0.60,
                  ),
                if (!appearance)
                  Align(
                    alignment: const Alignment(0.76, -0.55),
                    child: Transform.rotate(
                      angle: 0.18,
                      child: _ArtSticker(
                        icon: icon,
                        color: tint,
                        background: colors.surface,
                        size: welcome ? 36 : 30,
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
  const _Doodles({required this.tint, required this.ink, required this.accent});

  final Color tint;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 180);

    final backdrop = Path()
      ..moveTo(46, 49)
      ..cubicTo(73, 10, 120, 12, 160, 29)
      ..cubicTo(205, 42, 217, 82, 190, 126)
      ..cubicTo(167, 158, 110, 166, 71, 145)
      ..cubicTo(34, 127, 24, 80, 46, 49)
      ..close();
    canvas.drawPath(backdrop, Paint()..color = tint.withValues(alpha: 0.15));

    final line = Paint()
      ..color = ink.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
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

    final sparkle = Path()
      ..moveTo(54, 22)
      ..quadraticBezierTo(63, 22, 64, 12)
      ..quadraticBezierTo(65, 22, 74, 22)
      ..quadraticBezierTo(65, 23, 64, 32)
      ..quadraticBezierTo(63, 23, 54, 22);
    canvas.drawPath(sparkle, Paint()..color = accent);
    canvas.drawCircle(const Offset(38, 142), 7, Paint()..color = accent);

    final dot = Paint()..color = tint.withValues(alpha: 0.58);
    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 3; column++) {
        canvas.drawCircle(Offset(174 + column * 7, 146 + row * 7), 1.5, dot);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Doodles oldDelegate) =>
      tint != oldDelegate.tint ||
      ink != oldDelegate.ink ||
      accent != oldDelegate.accent;
}
