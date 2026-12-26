import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import 'browse_location_options.dart';
import 'onboarding_art.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.locationService});

  /// Bisa diganti di test.
  final LocationService? locationService;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _LocationPermissionNotice extends StatelessWidget {
  const _LocationPermissionNotice({
    required this.access,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final LocationAccess access;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final blocked = access == LocationAccess.blocked;

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_off_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    blocked
                        ? strings.locationPermissionPermanent
                        : strings.locationPermissionDenied,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: blocked ? onOpenSettings : onRetry,
                child: Text(blocked ? strings.openSettings : strings.retry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageState extends State<OnboardingPage>
    with WidgetsBindingObserver {
  late final _pages = PageController(
    initialPage: AppPreferences.of(context)!.onboardingStep.index,
  );
  late final LocationService _location =
      widget.locationService ?? const GeolocatorLocationService();

  LocationAccess? _locationAccess;
  bool _locationRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppPreferences.of(context)!.onboardingStep ==
          OnboardingStep.location) {
        _requestLocationPermission();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Setelah kembali dari Pengaturan, cek ulang izin yang tadinya ditolak.
    if (state == AppLifecycleState.resumed &&
        _locationAccess == LocationAccess.blocked) {
      _refreshLocationAccess();
    }
  }

  Future<void> _requestLocationPermission() async {
    if (_locationRequested) return;
    _locationRequested = true;
    await _updateLocationAccess(request: true);
  }

  Future<void> _refreshLocationAccess() async {
    await _updateLocationAccess(request: false);
  }

  Future<void> _updateLocationAccess({required bool request}) async {
    try {
      final access = await _location.checkAccess(request: request);
      if (!mounted) return;
      setState(() => _locationAccess = access);
    } catch (_) {
      // Platform tanpa dukungan izin lokasi: biarkan pilihan area tetap jalan.
    }
  }

  Future<void> _openLocationSettings() async {
    try {
      await _location.openAppSettings();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.strings.locationPermissionPermanent)),
        );
    }
  }

  void _goToPage(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: AppMotion.slow,
        curve: AppMotion.easeSoft,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.of(context)!;
    final step = preferences.onboardingStep;
    if (step == OnboardingStep.complete) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final canGoBack = step != OnboardingStep.welcome;

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canGoBack) _goToPage(step.index - 1);
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => preferences.setOnboardingStep(
                          OnboardingStep.complete,
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurfaceVariant,
                        ),
                        child: Text(context.strings.onboardingSkip),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: OnboardingStep.complete.index,
                      allowImplicitScrolling: true,
                      onPageChanged: (page) {
                        final current = preferences.onboardingStep;
                        if (current != OnboardingStep.complete &&
                            page != current.index) {
                          preferences.setOnboardingStep(
                            OnboardingStep.values[page],
                          );
                        }
                        if (page == OnboardingStep.location.index) {
                          _requestLocationPermission();
                        }
                      },
                      itemBuilder: (context, page) => _buildStep(
                        context,
                        preferences,
                        OnboardingStep.values[page],
                      ),
                    ),
                  ),
                  _buildFooter(context, preferences),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(
    BuildContext context,
    AppPreferences preferences,
    OnboardingStep step,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final (title, description, options) = switch (step) {
      OnboardingStep.welcome => (
        strings.onboardingWelcome,
        strings.onboardingWelcomeBody,
        null,
      ),
      OnboardingStep.appearance => (
        strings.onboardingAppearance,
        strings.onboardingAppearanceBody,
        _buildAppearance(context, preferences),
      ),
      _ => (
        strings.onboardingLocation,
        strings.onboardingLocationBody,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrowseLocationOptions(preferences: preferences),
            if (_locationAccess case final access?
                when access != LocationAccess.granted) ...[
              const SizedBox(height: AppSpacing.sm),
              _LocationPermissionNotice(
                access: access,
                onRetry: () => _updateLocationAccess(request: true),
                onOpenSettings: _openLocationSettings,
              ),
            ],
          ],
        ),
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        key: PageStorageKey(step),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: OnboardingArt(step: step)),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (options != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  options,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, AppPreferences preferences) {
    final strings = context.strings;
    final colors = Theme.of(context).colorScheme;
    final step = preferences.onboardingStep;
    final last = step == OnboardingStep.location;
    void finish() => preferences.setOnboardingStep(OnboardingStep.complete);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: step == OnboardingStep.welcome
                    ? null
                    : () => _goToPage(step.index - 1),
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                child: Text(strings.onboardingPrevious),
              ),
            ),
          ),
          Semantics(
            liveRegion: true,
            label: strings.onboardingProgress(step.index + 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (
                  var index = 0;
                  index < OnboardingStep.complete.index;
                  index++
                )
                  Semantics(
                    selected: index == step.index,
                    child: IconButton(
                      tooltip: strings.onboardingProgress(index + 1),
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => _goToPage(index),
                      icon: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : AppMotion.base,
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: index == step.index
                              ? colors.primary
                              : colors.onSurfaceVariant.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: last ? finish : () => _goToPage(step.index + 1),
                child: Text(
                  last
                      ? strings.onboardingContinueToSignIn
                      : strings.onboardingNext,
                  textAlign: TextAlign.end,
                ),
              ),
            ),
          ),
        ],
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
            for (final (language, flag, label) in const [
              ('id', '🇮🇩', 'Bahasa Indonesia'),
              ('en', '🇺🇸', 'English (US)'),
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(flag, style: const TextStyle(fontSize: 18)),
                        Flexible(
                          child: Text(label, textAlign: TextAlign.center),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
            side: BorderSide(color: colors.outlineVariant),
          ),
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
}
