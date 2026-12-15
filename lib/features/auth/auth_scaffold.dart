import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/living_blob_hero.dart';

/// Kerangka halaman Masuk dan Daftar.
///
/// Susunannya mengikuti halaman autentikasi Instagram: dropdown bahasa di
/// paling atas, branding di tengah, lalu form. Tombol pindah halaman
/// ditempel penuh di bagian bawah.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.form,
    required this.footerLabel,
    required this.onFooterPressed,
    this.onBackPressed,
    this.registration = false,
  });

  final Widget form;
  final String footerLabel;
  final VoidCallback onFooterPressed;
  final VoidCallback? onBackPressed;
  final bool registration;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                children: [
                  Row(
                    children: [
                      if (onBackPressed != null ||
                          Navigator.of(context).canPop())
                        IconButton(
                          onPressed:
                              onBackPressed ??
                              () => Navigator.of(context).pop(),
                          tooltip: context.strings.back,
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        const SizedBox(height: 48),
                    ],
                  ),
                  const Center(child: _LanguageSelector()),
                  const SizedBox(height: AppSpacing.sm),
                  _Branding(registration: registration),
                  const SizedBox(height: AppSpacing.lg),
                  form,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onFooterPressed,
                  child: Text(footerLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Branding extends StatelessWidget {
  const _Branding({required this.registration});

  final bool registration;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final text = Theme.of(context).textTheme;

    return LivingBlobHero(
      state: LivingBlobState.welcome,
      amber: registration,
      title: registration ? strings.registerHeroTitle : strings.loginHeroTitle,
      description: strings.authTagline,
      label: Row(
        children: [
          Image.asset(
            'assets/icons/aksesku-icon.png',
            key: const ValueKey('brand-wordmark'),
            width: 34,
            height: 35,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'AksesKu',
              style: text.titleSmall?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preferences = AppPreferences.of(context);

    return Semantics(
      label: context.strings.chooseLanguage,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.language_rounded,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: preferences?.language ?? 'id',
              borderRadius: BorderRadius.circular(AppRadius.button),
              style: theme.textTheme.labelMedium,
              icon: Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              items: const [
                DropdownMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: preferences == null
                  ? null
                  : (value) {
                      if (value != null) preferences.setLanguage(value);
                    },
            ),
          ),
        ],
      ),
    );
  }
}
