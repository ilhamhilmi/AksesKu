import 'package:material_ui/material_ui.dart';

import '../design_system/app_tokens.dart';
import '../l10n/l10n.dart';

/// Placeholder statis: ukuran meniru konten tanpa menjadwalkan frame tambahan.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    super.key,
    this.width,
    this.height,
    this.radius = AppRadius.pill,
    this.color,
    this.label,
  });

  final double? width;
  final double? height;
  final double radius;
  final Color? color;
  final String? label;

  static Widget imageFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool sync,
  ) => sync || frame != null ? child : const SkeletonBlock(radius: 0);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}

class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, required this.label, this.count = 2});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Column(
        spacing: AppSpacing.lg,
        children: [
          for (var i = 0; i < count; i++)
            const Row(
              spacing: AppSpacing.md,
              children: [
                SkeletonBlock(width: 40, height: 40),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.sm,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 0.42,
                        child: SkeletonBlock(height: 12),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.72,
                        child: SkeletonBlock(height: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class PostSkeleton extends StatelessWidget {
  const PostSkeleton({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            SkeletonRows(
              label: label ?? context.strings.loadingPosts,
              count: 1,
            ),
            const AspectRatio(
              aspectRatio: 4 / 3,
              child: SkeletonBlock(radius: AppRadius.input),
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBlock(width: 140, height: 16),
            ),
            const SkeletonBlock(height: 12),
          ],
        ),
      ),
    );
  }
}
