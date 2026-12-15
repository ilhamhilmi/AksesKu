import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../core/config/browse_location.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import '../../widgets/living_blob.dart';
import 'area_picker.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.of(context)!;
    final step = preferences.onboardingStep;
    if (step == OnboardingStep.complete) return const SizedBox.shrink();

    final strings = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (title, description, blob, tint) = switch (step) {
      OnboardingStep.welcome => (
        strings.onboardingWelcome,
        strings.onboardingWelcomeBody,
        LivingBlobState.welcome,
        AppColors.primary100,
      ),
      OnboardingStep.appearance => (
        strings.onboardingAppearance,
        strings.onboardingAppearanceBody,
        LivingBlobState.idle,
        AppColors.sand100,
      ),
      _ => (
        strings.onboardingLocation,
        strings.onboardingLocationBody,
        LivingBlobState.exploration,
        AppColors.secondary100,
      ),
    };
    final background = theme.brightness == Brightness.light
        ? tint
        : Color.alphaBlend(tint.withValues(alpha: 0.12), colors.surface);
    final canGoBack = step != OnboardingStep.welcome;
    void goBack() =>
        preferences.setOnboardingStep(OnboardingStep.values[step.index - 1]);

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canGoBack) goBack();
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          image: const DecorationImage(
            image: AssetImage('assets/onboarding/grain.png'),
            repeat: ImageRepeat.repeat,
            filterQuality: FilterQuality.none,
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 48,
                        child: Row(
                          children: [
                            if (canGoBack) BackButton(onPressed: goBack),
                            Expanded(
                              child: Semantics(
                                label: strings.onboardingProgress(
                                  step.index + 1,
                                ),
                                liveRegion: true,
                                child: Row(
                                  spacing: AppSpacing.sm,
                                  children: [
                                    for (var index = 0; index < 3; index++)
                                      Expanded(
                                        child: AnimatedContainer(
                                          duration:
                                              MediaQuery.disableAnimationsOf(
                                                context,
                                              )
                                              ? Duration.zero
                                              : AppMotion.base,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            color: index == step.index
                                                ? colors.primary
                                                : colors.onSurfaceVariant
                                                      .withValues(alpha: 0.28),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.pill,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                key: ValueKey(step),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.lg,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Semantics(
                                          header: true,
                                          child: Text(
                                            title,
                                            style:
                                                theme.textTheme.headlineLarge,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        Center(
                                          child: LivingBlob(
                                            state: blob,
                                            size: step == OnboardingStep.welcome
                                                ? 190
                                                : 120,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        Text(
                                          description,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                        if (step ==
                                            OnboardingStep.appearance) ...[
                                          const SizedBox(height: AppSpacing.lg),
                                          _buildAppearance(
                                            context,
                                            preferences,
                                          ),
                                        ],
                                        if (step ==
                                            OnboardingStep.location) ...[
                                          const SizedBox(height: AppSpacing.lg),
                                          _buildLocation(context, preferences),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.sm,
                          bottom: AppSpacing.lg,
                        ),
                        child: FilledButton(
                          onPressed: () => preferences.setOnboardingStep(
                            OnboardingStep.values[step.index + 1],
                          ),
                          child: Text(
                            step == OnboardingStep.location
                                ? strings.onboardingContinueToSignIn
                                : strings.onboardingNext,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppearance(BuildContext context, AppPreferences preferences) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            for (final (language, label) in const [
              ('id', 'Bahasa Indonesia'),
              ('en', 'English (US)'),
            ])
              Expanded(
                child: Semantics(
                  selected: preferences.language == language,
                  child: OutlinedButton(
                    onPressed: () => preferences.setLanguage(language),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.onSurface,
                      backgroundColor: preferences.language == language
                          ? colors.primaryContainer
                          : colors.surface,
                      side: preferences.language == language
                          ? BorderSide(color: colors.primary)
                          : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                    ),
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.input),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(context.strings.darkMode),
            value: preferences.dark,
            onChanged: preferences.setDark,
          ),
        ),
      ],
    );
  }

  Widget _buildLocation(BuildContext context, AppPreferences preferences) {
    final strings = context.strings;
    final location = preferences.browseLocation;
    final colors = Theme.of(context).colorScheme;
    final nearby = location.scope == BrowseLocationScope.nearby;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (scope, icon, label, details, onTap) in [
          (
            BrowseLocationScope.nearby,
            Icons.my_location_rounded,
            strings.onboardingNearby,
            strings.onboardingNearbyHint,
            () => preferences.setBrowseLocation(
              BrowseLocation.nearby(
                location.radiusKm ?? BrowseLocation.defaultRadius,
              ),
            ),
          ),
          (
            BrowseLocationScope.area,
            Icons.location_city_rounded,
            strings.onboardingChooseArea,
            location.areaName,
            () async {
              final area = await pickBrowseArea(context);
              if (context.mounted && area != null) {
                await preferences.setBrowseLocation(area);
              }
            },
          ),
          (
            BrowseLocationScope.everywhere,
            Icons.public_rounded,
            strings.onboardingEverywhere,
            null,
            () => preferences.setBrowseLocation(
              const BrowseLocation.everywhere(),
            ),
          ),
        ]) ...[
          Material(
            color: scope == location.scope
                ? colors.primaryContainer
                : colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.input),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(icon),
              title: Text(label),
              subtitle: details == null ? null : Text(details),
              selected: scope == location.scope,
              trailing: Icon(
                scope == BrowseLocationScope.area
                    ? Icons.chevron_right_rounded
                    : scope == location.scope
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
              ),
              onTap: onTap,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (scope == BrowseLocationScope.nearby && nearby)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final km in BrowseLocation.radiusOptions)
                    ChoiceChip(
                      label: Text('$km km'),
                      selected: km == location.radiusKm,
                      onSelected: (_) => preferences.setBrowseLocation(
                        BrowseLocation.nearby(km),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
