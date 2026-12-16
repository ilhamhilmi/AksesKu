import 'package:material_ui/material_ui.dart';

enum LivingBlobState {
  idle('idle'),
  welcome('welcome'),
  loading('loading'),
  empty('empty'),
  notFound('not_found'),
  error('error'),
  offline('offline'),
  locationUnavailable('location_unavailable'),
  success('success'),
  achievement('achievement'),
  exploration('exploration'),
  contribution('contribution'),
  arrival('arrival');

  const LivingBlobState(this.assetName);

  final String assetName;
}

/// Decorative companion. The surrounding UI supplies the actual status text.
class LivingBlob extends StatelessWidget {
  const LivingBlob({
    super.key,
    this.state = LivingBlobState.idle,
    this.size = 96,
    this.animate = false,
  });

  final LivingBlobState state;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/living_blob/${state.assetName}.png',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    final floats =
        (animate || state == LivingBlobState.loading) &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    return floats ? _FloatingBlob(child: image) : image;
  }
}

class _FloatingBlob extends StatefulWidget {
  const _FloatingBlob({required this.child});

  final Widget child;

  @override
  State<_FloatingBlob> createState() => _FloatingBlobState();
}

class _FloatingBlobState extends State<_FloatingBlob>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: _float
        .drive(CurveTween(curve: Curves.easeInOut))
        .drive(Tween(begin: Offset.zero, end: const Offset(0, -0.08))),
    child: widget.child,
  );
}
