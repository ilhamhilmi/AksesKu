import 'package:flutter/material.dart';

import '../design_system/app_colors.dart';
import '../design_system/app_tokens.dart';
import 'level_badge.dart';

/// Baris identitas pemosting. Dipakai di kartu timeline dan halaman detail.
class PosterRow extends StatelessWidget {
  const PosterRow({
    super.key,
    required this.name,
    this.subtitle,
    this.posterLikeTotal,
    this.avatarUrl,
    this.onTap,
  });

  final String name;
  final String? subtitle;
  final int? posterLikeTotal;
  final String? avatarUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: subtitle == null
          ? 'Diposting oleh $name'
          : 'Diposting oleh $name, $subtitle',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary100,
                foregroundImage: avatarUrl?.isNotEmpty == true
                    ? NetworkImage(avatarUrl!)
                    : null,
                child: Text(
                  _initials(name),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        if ((posterLikeTotal ?? 0) >= 25) ...[
                          const SizedBox(width: AppSpacing.xs),
                          LevelBadge(
                            totalLikes: posterLikeTotal ?? 0,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.inkMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';

  return parts.take(2).map((part) => part.substring(0, 1).toUpperCase()).join();
}
