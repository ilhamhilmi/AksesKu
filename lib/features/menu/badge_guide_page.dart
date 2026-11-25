import 'package:flutter/material.dart';

import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/level_badge.dart';

const _midnight = Color(0xFF0D172B);
const _panel = Color(0xFF17243B);
const _champagne = Color(0xFFE0C99A);
const _pearl = Color(0xFFF8F6F1);
const _mist = Color(0xFFCAD2DE);
const _hairline = Color(0xFF46516A);

class BadgeGuidePage extends StatelessWidget {
  const BadgeGuidePage({super.key, this.totalLikes});

  final int? totalLikes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: _midnight,
      appBar: AppBar(
        backgroundColor: _midnight,
        foregroundColor: _pearl,
        centerTitle: true,
        title: Text(
          'Panduan Badge',
          style: text.titleLarge?.copyWith(color: _pearl, fontFamily: 'serif'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          const _BadgePodium(),
          const SizedBox(height: AppSpacing.lg),
          _BadgeProgress(totalLikes: totalLikes),
          const SizedBox(height: AppSpacing.xxl),
          const _SectionLabel('PANDUAN KONTRIBUSI'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Cara mendapatkan badge',
            style: text.headlineSmall?.copyWith(
              color: _pearl,
              fontFamily: 'serif',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Like dari semua postinganmu yang masih tayang dijumlahkan. '
            'Di samping username, kamu akan melihat badge tertinggi yang sudah kamu raih.',
            style: text.bodyMedium?.copyWith(color: _mist),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: _champagne, width: 2)),
            ),
            child: Text(
              'Misalnya, 10 like dari satu postingan dan 15 dari postingan lain '
              'sudah cukup untuk meraih Perunggu.',
              style: text.bodyMedium?.copyWith(color: _pearl),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          const _SectionLabel('KOLEKSI BADGE'),
          const SizedBox(height: AppSpacing.md),
          for (final level in BadgeLevel.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Card(
                margin: EdgeInsets.zero,
                color: Color.lerp(_panel, level.color, 0.07),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  side: BorderSide(
                    color: Color.lerp(_panel, level.color, 0.55)!,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LEVEL 0${level.number}   /   ${switch (level) {
                          BadgeLevel.bronze => 'PERUNGGU',
                          BadgeLevel.silver => 'PERAK',
                          BadgeLevel.gold => 'EMAS',
                        }}',
                        style: text.labelSmall?.copyWith(
                          letterSpacing: 1.7,
                          color: Color.lerp(level.color, _pearl, 0.55),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        level.title,
                        style: text.titleLarge?.copyWith(
                          color: _pearl,
                          fontFamily: 'serif',
                        ),
                      ),
                      Text(
                        'Minimal ${level.minimumLikes} like',
                        style: text.labelLarge?.copyWith(color: _champagne),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(switch (level) {
                        BadgeLevel.bronze =>
                          'Kontribusimu mulai membantu pengguna lain.',
                        BadgeLevel.silver =>
                          'Kontribusimu sudah membantu lebih banyak pengguna.',
                        BadgeLevel.gold =>
                          'Kontribusimu jadi teladan bagi komunitas.',
                      }, style: text.bodyMedium?.copyWith(color: _mist)),
                      const Divider(height: AppSpacing.xxxl, color: _hairline),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            'Contoh tampilan',
                            style: text.labelSmall?.copyWith(color: _mist),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  '@contoh_pengguna',
                                  style: text.titleSmall?.copyWith(
                                    color: _pearl,
                                  ),
                                ),
                              ),
                              LevelBadge(
                                totalLikes: level.minimumLikes,
                                size: 16,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: _champagne, letterSpacing: 1.8),
        ),
      ),
      const SizedBox(width: AppSpacing.md),
      const Expanded(child: Divider(color: _hairline)),
    ],
  );
}

class _BadgePodium extends StatelessWidget {
  const _BadgePodium();

  static const _glint = Icon(Icons.auto_awesome, color: _champagne, size: 14);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: const Color(0xFFAD9669)),
        boxShadow: AppShadows.lifted,
        gradient: const RadialGradient(
          center: Alignment(0, -0.45),
          radius: 0.94,
          colors: [Color(0xFF4B4550), Color(0xFF202C46), _midnight],
          stops: [0, 0.52, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _glint,
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    'Podium Badge',
                    textAlign: TextAlign.center,
                    style: text.titleLarge?.copyWith(color: AppColors.white),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                _glint,
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            LayoutBuilder(
              builder: (context, constraints) {
                final size = (constraints.maxWidth / 5.5).clamp(24.0, 64.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (level, metal, height) in [
                      (BadgeLevel.silver, 'Perak', 68.0),
                      (BadgeLevel.gold, 'Emas', 102.0),
                      (BadgeLevel.bronze, 'Perunggu', 52.0),
                    ])
                      Expanded(
                        child: Column(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    level.color,
                                    Colors.white,
                                    level.color,
                                    Color.lerp(level.color, Colors.black, 0.5)!,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: level.color.withValues(
                                      alpha: level == BadgeLevel.gold
                                          ? 0.55
                                          : 0.35,
                                    ),
                                    blurRadius: level == BadgeLevel.gold
                                        ? 28
                                        : 18,
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.35, -0.5),
                                      colors: [
                                        Color.lerp(
                                          level.color,
                                          AppColors.primary950,
                                          0.62,
                                        )!,
                                        AppColors.primary950,
                                      ],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.xs,
                                    ),
                                    child: LevelBadge(
                                      totalLikes: level.minimumLikes,
                                      size: size,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              width: double.infinity,
                              constraints: BoxConstraints(minHeight: height),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  stops: const [0, 0.07, 1],
                                  colors: [
                                    Color.lerp(
                                      level.color,
                                      Colors.white,
                                      0.65,
                                    )!,
                                    Color.lerp(
                                      level.color,
                                      AppColors.primary950,
                                      0.58,
                                    )!,
                                    AppColors.primary950,
                                  ],
                                ),
                                border: Border.all(color: level.color),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(AppRadius.input),
                                ),
                              ),
                              child: Text(
                                '$metal\n${level.minimumLikes} like',
                                textAlign: TextAlign.center,
                                style: text.labelSmall?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeProgress extends StatelessWidget {
  const _BadgeProgress({required this.totalLikes});

  final int? totalLikes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final likes = totalLikes;
    BadgeLevel? next;
    if (likes != null) {
      for (final level in BadgeLevel.values) {
        if (likes < level.minimumLikes) {
          next = level;
          break;
        }
      }
    }
    final goal = (next ?? BadgeLevel.gold).minimumLikes;
    final progressLabel = likes == null
        ? 'Progres belum tersedia. Coba buka kembali dari profil.'
        : next == null
        ? '$likes like · Level tertinggi tercapai'
        : '$likes dari $goal like menuju ${next.title}';

    return Card(
      margin: EdgeInsets.zero,
      color: _panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: _hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionLabel('PENCAPAIANMU'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Progres badge kamu',
              style: text.titleLarge?.copyWith(
                color: _pearl,
                fontFamily: 'serif',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              progressLabel,
              style: text.labelLarge?.copyWith(color: _champagne),
            ),
            if (likes != null) ...[
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: likes.clamp(0, goal) / goal,
                minHeight: 8,
                color: _champagne,
                backgroundColor: _hairline,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                semanticsLabel: progressLabel,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              likes != null && next == null
                  ? 'Terus berbagi informasi aksesibilitas. Kontribusimu '
                        'bisa jadi inspirasi bagi pengguna lain!'
                  : 'Terus bagikan informasi aksesibilitas. Setiap postingan '
                        'bisa membantu orang lain dan mendekatkanmu ke badge berikutnya!',
              style: text.bodyMedium?.copyWith(color: _mist),
            ),
          ],
        ),
      ),
    );
  }
}
