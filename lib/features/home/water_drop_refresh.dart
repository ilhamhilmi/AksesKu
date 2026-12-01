import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '../../design_system/app_colors.dart';
import '../../l10n/l10n.dart';

const _maxWaveDepth = 83.0;

/// WaterDropMaterial-style artwork over Flutter's native refresh gesture.
class WaterDropRefresh extends StatefulWidget {
  const WaterDropRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<WaterDropRefresh> createState() => _WaterDropRefreshState();
}

class _WaterDropRefreshState extends State<WaterDropRefresh>
    with SingleTickerProviderStateMixin {
  late final _pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  );
  RefreshIndicatorStatus? _status;
  double _releasePull = 0;

  void _onStatus(RefreshIndicatorStatus? status) {
    if (status == RefreshIndicatorStatus.snap) _releasePull = _pull.value;
    setState(() => _status = status);
    if (status == RefreshIndicatorStatus.snap ||
        status == RefreshIndicatorStatus.canceled) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _pull.value = 0;
      } else {
        _pull.reverse();
      }
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        (_status != RefreshIndicatorStatus.drag &&
            _status != RefreshIndicatorStatus.armed)) {
      return false;
    }
    final delta = switch (notification) {
      OverscrollNotification(:final overscroll) => -overscroll,
      ScrollUpdateNotification(:final scrollDelta) => -(scrollDelta ?? 0),
      _ => 0.0,
    };
    if (delta != 0) {
      _pull.value = (_pull.value + delta / 120).clamp(0.0, 1.0);
    }
    return false;
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final refreshing =
        _status == RefreshIndicatorStatus.snap ||
        _status == RefreshIndicatorStatus.refresh;
    final finished = _status == RefreshIndicatorStatus.done;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const dot = Icon(Icons.circle, size: 5, color: Colors.white);
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator.noSpinner(
            onRefresh: widget.onRefresh,
            onStatusChange: _onStatus,
            child: widget.child,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 120,
          child: IgnorePointer(
            child: Semantics(
              liveRegion: refreshing,
              label: refreshing ? context.strings.refreshingHome : null,
              child: CustomPaint(
                painter: _WaterDropPainter(_pull),
                child: AnimatedOpacity(
                  duration: finished && !reduceMotion
                      ? const Duration(milliseconds: 160)
                      : Duration.zero,
                  opacity: _status == null || finished ? 0 : 1,
                  child: AnimatedBuilder(
                    animation: _pull,
                    builder: (context, child) {
                      final attachedY = _maxWaveDepth * _pull.value + 10;
                      const restingY = 55.0;
                      final double centerY;
                      if (refreshing || finished) {
                        final remaining = _releasePull == 0
                            ? 0.0
                            : _pull.value / _releasePull;
                        centerY =
                            restingY +
                            (_maxWaveDepth * _releasePull + 10 - restingY) *
                                remaining;
                      } else {
                        centerY = attachedY;
                      }
                      return Align(
                        alignment: Alignment.topCenter,
                        child: Transform.translate(
                          offset: Offset(0, centerY - 18),
                          child: Transform.scale(
                            scale: refreshing || finished
                                ? 1
                                : (_pull.value * 3).clamp(0.0, 1.0),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: SizedBox.square(
                      dimension: 36,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.secondary400,
                        ),
                        child: Center(
                          child: refreshing && !reduceMotion
                              ? const SpinKitFadingFour(
                                  color: Colors.white,
                                  size: 23,
                                )
                              : const SizedBox.square(
                                  dimension: 14,
                                  child: Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: [dot, dot, dot, dot],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WaterDropPainter extends CustomPainter {
  _WaterDropPainter(this.pull) : super(repaint: pull);

  final Animation<double> pull;

  @override
  void paint(Canvas canvas, Size size) {
    if (pull.value == 0) return;
    final center = size.width / 2;
    final depth = _maxWaveDepth * pull.value;
    final wave = Path()
      ..moveTo(0, 0)
      ..cubicTo(center * 0.65, 0, center - 26, depth, center, depth)
      ..cubicTo(center + 26, depth, center * 1.35, 0, size.width, 0)
      ..close();
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [AppColors.primary600, AppColors.secondary400],
      stops: [0.25, 1],
    );
    canvas.drawPath(
      wave,
      Paint()
        ..shader = gradient.createShader(
          Rect.fromLTWH(0, 0, size.width, depth),
        ),
    );
  }

  @override
  bool shouldRepaint(_WaterDropPainter oldDelegate) => oldDelegate.pull != pull;
}
