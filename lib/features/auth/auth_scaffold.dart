import 'package:flutter/material.dart';


import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';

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
      backgroundColor: AppColors.canvas,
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
                          tooltip: 'Kembali',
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
          'Berbagi info aksesibilitas tempat publik.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }
}

class _LanguageSelector extends StatefulWidget {
  const _LanguageSelector();

  @override
  State<_LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<_LanguageSelector> {
  static const _languages = ['Bahasa Indonesia', 'English'];

  String _selected = _languages.first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: 'Pilih bahasa aplikasi',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.language_rounded,
            size: 20,
            color: AppColors.inkMuted,
          ),
          const SizedBox(width: AppSpacing.xs),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selected,
              borderRadius: BorderRadius.circular(AppRadius.button),
              style: theme.textTheme.labelMedium,
              icon: const Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: AppColors.inkMuted,
              ),
              items: [
                for (final language in _languages)
                  DropdownMenuItem(value: language, child: Text(language)),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selected = value);
              },
            ),
          ),
        ],
      ),
    );
  }
}
