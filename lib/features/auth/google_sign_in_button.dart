import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/profile_bootstrap.dart';
import '../../core/config/env.dart';
import '../../l10n/l10n.dart';
import '../../widgets/button_loading_blob.dart';

/// Harus sama dengan skema deep link di AndroidManifest dan Info.plist.
const oauthRedirectUrl = 'io.supabase.aksesku://login-callback/';

Future<void>? _googleSignInInitialized;

/// Masuk atau daftar dengan Google lewat Supabase.
///
/// Android memakai pemilih akun native Google, sedangkan web dan platform lain
/// tetap memakai OAuth redirect Supabase.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key});

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _loading = false;

  Future<void> _signIn() async {
    if (_loading) return;
    if (!Env.hasSupabaseConfig) {
      _showMessage(context.strings.databaseNotConfigured);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final nativeAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      if (nativeAndroid) {
        await _signInWithGoogleAndroid();
      } else {
        final launched = await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? Uri.base.origin : oauthRedirectUrl,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
        if (!launched && mounted) {
          _showMessage(context.strings.googleSignInFailed);
        }
      }
    } on GoogleSignInException catch (error) {
      if (error.code != GoogleSignInExceptionCode.canceled && mounted) {
        _showMessage(context.strings.googleSignInFailed);
      }
    } on AuthException {
      if (mounted) _showMessage(context.strings.googleSignInFailed);
    } catch (_) {
      if (mounted) _showMessage(context.strings.loginConnection);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogleAndroid() async {
    final serverClientId = Env.googleWebClientId;
    if (serverClientId.isEmpty) {
      throw StateError('GOOGLE_WEB_CLIENT_ID belum dikonfigurasi.');
    }
    final initialized = _googleSignInInitialized ??= GoogleSignIn.instance
        .initialize(serverClientId: serverClientId);
    try {
      await initialized;
    } catch (_) {
      _googleSignInInitialized = null;
      rethrow;
    }

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google tidak mengembalikan ID token.');
    }

    final client = Supabase.instance.client;
    await client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
    await ensureProfile(client);
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _loading ? null : _signIn,
      icon: _loading
          ? ButtonLoadingBlob(label: context.strings.loggingIn)
          : Image.asset(
              'assets/icons/google_logo.png',
              width: 18,
              height: 18,
              excludeFromSemantics: true,
            ),
      label: Text(
        _loading
            ? context.strings.loggingIn
            : context.strings.continueWithGoogle,
      ),
    );
  }
}
