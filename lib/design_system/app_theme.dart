import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final ThemeData light = _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary600,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.primary100,
      onPrimaryContainer: AppColors.primary900,
      secondary: AppColors.white,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.primary100,
      onSecondaryContainer: AppColors.primary900,
      tertiary: AppColors.info700,
      onTertiary: AppColors.white,
      error: AppColors.danger600,
      onError: AppColors.white,
      errorContainer: AppColors.danger50,
      onErrorContainer: AppColors.danger700,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.canvas,
      surfaceContainer: AppColors.surfaceMuted,
      surfaceContainerHigh: AppColors.surfaceMuted,
      surfaceContainerHighest: AppColors.sand100,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
      inverseSurface: AppColors.surfaceInverse,
      onInverseSurface: AppColors.inkInverse,
      shadow: AppColors.ink,
      scrim: AppColors.overlay,
    ),
  );

  static final ThemeData dark = _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFAAC7FF),
      onPrimary: Color(0xFF062453),
      primaryContainer: Color(0xFF243E68),
      onPrimaryContainer: Color(0xFFD7E5FF),
      secondary: Color(0xFFF7CD8A),
      onSecondary: Color(0xFF422B05),
      secondaryContainer: Color(0xFF243E68),
      onSecondaryContainer: Color(0xFFD7E5FF),
      tertiary: Color(0xFF90D4F8),
      onTertiary: Color(0xFF00344A),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF601410),
      errorContainer: Color(0xFF591E1A),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: Color(0xFF161A22),
      onSurface: Color(0xFFF0F0F5),
      onSurfaceVariant: Color(0xFFC2C7D4),
      surfaceContainerLowest: Color(0xFF10131A),
      surfaceContainerLow: Color(0xFF161A22),
      surfaceContainer: Color(0xFF212632),
      surfaceContainerHigh: Color(0xFF2A303D),
      surfaceContainerHighest: Color(0xFF343B4A),
      outline: Color(0xFF9098AA),
      outlineVariant: Color(0xFF434A59),
      inverseSurface: Color(0xFFE3E7F1),
      onInverseSurface: Color(0xFF282D37),
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final light = scheme.brightness == Brightness.light;
    final text = light
        ? AppTypography.textTheme
        : AppTypography.textTheme
              .apply(
                bodyColor: scheme.onSurface,
                displayColor: scheme.onSurface,
              )
              .copyWith(
                labelSmall: AppTypography.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              );
    final action = light ? AppColors.primary700 : scheme.primary;
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      fontFamily: AppFonts.sans,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          shape: buttonShape,
          textStyle: AppTypography.textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: scheme.surface,
          minimumSize: const Size(0, 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          shape: buttonShape,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: AppTypography.textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: action,
          minimumSize: const Size(0, 44),
          shape: buttonShape,
          textStyle: AppTypography.textTheme.labelMedium,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        hintStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.input)),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.input)),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.input)),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: light ? AppColors.ink : scheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 14,
          color: light ? AppColors.inkInverse : scheme.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
