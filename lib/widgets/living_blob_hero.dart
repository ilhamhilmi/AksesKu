import 'package:material_ui/material_ui.dart';

import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import 'living_blob.dart';

/// The FigCraft hero artwork with text and mascot kept as separate widgets.
class LivingBlobHero extends StatelessWidget {
  const LivingBlobHero({
    super.key,
    required this.label,
    required this.title,
    required this.description,
    required this.state,
    this.amber = false,
  });

  final Widget label;
  final String title;
  final String description;
  final LivingBlobState state;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final exploration = state == LivingBlobState.exploration;

    return DecoratedBox(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(
            amber
                ? 'assets/living_blob/hero_amber.png'
                : 'assets/living_blob/hero_blue.png',
          ),
          fit: BoxFit.fill,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final blobSize = (constraints.maxWidth * 0.4).clamp(0.0, 140.0);

          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 151),
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    blobSize + AppSpacing.sm,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      label,
                      const SizedBox(height: AppSpacing.sm),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: text.headlineLarge?.copyWith(
                            fontSize: exploration ? 32 : 23,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        description,
                        style: text.bodySmall?.copyWith(
                          fontSize: exploration ? 13 : 12,
                          fontWeight: exploration
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: AppColors.inkMuted,
                          height: 1.3,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: exploration ? 0 : -8,
                  bottom: exploration ? 8 : 16,
                  end: AppSpacing.sm,
                  child: Center(
                    child: LivingBlob(state: state, size: blobSize),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
