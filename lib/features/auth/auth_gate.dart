import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../shell/dock_shell.dart';
import 'login_page.dart';

/// Aplikasi hanya bisa dipakai setelah masuk.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.placeRepository, this.client});

  final PlaceRepository? placeRepository;
  final SupabaseClient? client;

  @override
  Widget build(BuildContext context) {
    final client = this.client;
    if (client == null) return const _MissingConfigPage();

    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session == null) return const LoginPage();
        return DockShell(placeRepository: placeRepository);
      },
    );
  }
}

class _MissingConfigPage extends StatelessWidget {
  const _MissingConfigPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'Supabase belum dikonfigurasi.\n'
            'Jalankan dengan --dart-define-from-file=config/dev.json.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
