import 'package:material_ui/material_ui.dart';

import '../../core/config/app_preferences.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';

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
  });

  final Widget form;
  final String footerLabel;
  final VoidCallback onFooterPressed;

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
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop())
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: context.strings.back,
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Center(child: _LanguageSelector()),
                  // Cukup jauh supaya menu dropdown tidak menutup branding.
                  const SizedBox(height: AppSpacing.hero),
                  const _Branding(),
                  const SizedBox(height: AppSpacing.xxxl),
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
  const _Branding();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Image.asset(
          'assets/icons/aksesku-icon.png',
          key: const ValueKey('brand-wordmark'),
          height: 64,
          semanticLabel: 'AksesKu',
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.strings.authTagline,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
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
