import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/profile_bootstrap.dart';
import '../../core/config/env.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/button_loading_blob.dart';
import 'auth_scaffold.dart';
import 'auth_validators.dart';
import 'google_sign_in_button.dart';
import 'register_page.dart';
import '../../l10n/l10n.dart';

/// Halaman Masuk. Submit memakai Supabase Auth.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.onBackPressed});

  final VoidCallback? onBackPressed;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    if (!Env.hasSupabaseConfig) {
      _showMessage(context.strings.databaseNotConfigured);
      return;
    }

    setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      await client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await ensureProfile(client);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(_authMessage(error));
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.strings.loginConnection);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRegister() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const RegisterPage()));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _authMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return context.strings.invalidCredentials;
    }
    if (message.contains('email not confirmed')) {
      return context.strings.emailUnconfirmed;
    }
    if (message.contains('too many requests')) {
      return context.strings.tooManyRequests;
    }
    return context.strings.loginFailed;
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      footerLabel: context.strings.createAccount,
      onFooterPressed: _openRegister,
      onBackPressed: widget.onBackPressed,
      form: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GoogleSignInButton(),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(
                      context.strings.or,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: context.strings.emailExample,
                ),
                validator: (value) =>
                    context.validationMessage(validateEmail(value)),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: context.strings.password,
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    tooltip: _obscurePassword
                        ? context.strings.showPassword
                        : context.strings.hidePassword,
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) =>
                    context.validationMessage(validatePassword(value)),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? ButtonLoadingBlob(label: context.strings.loggingIn)
                    : Text(context.strings.signIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
