import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/profile_bootstrap.dart';
import '../../core/config/env.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/skeleton.dart';
import 'auth_scaffold.dart';
import 'auth_validators.dart';
import 'login_page.dart';

/// Halaman Daftar. Submit memakai Supabase Auth.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreed = false;
  bool _agreementError = false;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    setState(() => _agreementError = !_agreed);
    if (!isValid || !_agreed) return;

    FocusScope.of(context).unfocus();
    if (!Env.hasSupabaseConfig) {
      _showMessage('Database belum dikonfigurasi.');
      return;
    }

    setState(() => _loading = true);
    final client = Supabase.instance.client;
    final username = _usernameController.text.trim();
    try {
      if (await client.rpc<bool>(
            'username_available',
            params: {'p_username': username},
          ) ==
          false) {
        if (mounted) _showMessage('Username sudah dipakai.');
        return;
      }
      final response = await client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {'name': _nameController.text.trim(), 'username': username},
      );
      await ensureProfile(client);
      if (!mounted) return;

      if (response.session != null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        _showMessage(
          'Akun dibuat. Cek email untuk konfirmasi, lalu masuk kembali.',
        );
        _openLogin();
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      // Auth masks trigger errors; recheck if another sign-up claimed it first.
      if (error.code == 'unexpected_failure') {
        try {
          final available = await client.rpc<bool>(
            'username_available',
            params: {'p_username': username},
          );
          if (!mounted) return;
          if (!available) {
            _showMessage('Username sudah dipakai.');
            return;
          }
        } on PostgrestException {
          if (!mounted) return;
        }
      }
      _showMessage(_authMessage(error));
    } catch (_) {
      if (!mounted) return;
      _showMessage('Pendaftaran belum berhasil. Periksa koneksi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const LoginPage()),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _authMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('already registered') ||
        message.contains('already been registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (message.contains('password')) {
      return 'Kata sandi belum memenuhi syarat.';
    }
    if (message.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Coba lagi nanti.';
    }
    return 'Pendaftaran belum berhasil. Coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AuthScaffold(
      footerLabel: 'Gunakan akun yang sudah ada',
      onFooterPressed: _openLogin,
      form: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: validateName,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.username],
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixText: '@',
                ),
                validator: validateUsername,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'emailkamu@email.com',
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Kata sandi',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    tooltip: _obscurePassword
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: validatePassword,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Konfirmasi kata sandi',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    tooltip: _obscureConfirm
                        ? 'Tampilkan konfirmasi kata sandi'
                        : 'Sembunyikan konfirmasi kata sandi',
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ulangi kata sandi.';
                  }
                  if (value != _passwordController.text) {
                    return 'Kata sandi tidak sama.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                value: _agreed,
                onChanged: (value) => setState(() {
                  _agreed = value ?? false;
                  if (_agreed) _agreementError = false;
                }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Saya menyetujui Kebijakan Privasi dan Ketentuan Layanan '
                  'AksesKu.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (_agreementError)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: Text(
                    'Setujui kebijakan privasi dan ketentuan untuk melanjutkan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.danger600,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SkeletonBlock(
                        width: 60,
                        height: 16,
                        label: 'Mendaftarkan akun',
                      )
                    : const Text('Daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
