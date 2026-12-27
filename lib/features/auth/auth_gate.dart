import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_preferences.dart';
import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_tokens.dart';
import '../shell/dock_shell.dart';
import 'login_page.dart';
import '../../l10n/l10n.dart';

/// Aplikasi hanya bisa dipakai setelah masuk.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    this.placeRepository,
    this.client,
    this.locationService,
  });

  final PlaceRepository? placeRepository;
  final SupabaseClient? client;
  final LocationService? locationService;

  @override
  Widget build(BuildContext context) {
    final client = this.client;
    if (client == null) return const _MissingConfigPage();
    final preferences = AppPreferences.of(context);

    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session == null) {
          return LoginPage(
            onBackPressed: preferences == null
                ? null
                : () => preferences.setOnboardingStep(OnboardingStep.welcome),
          );
        }
        return DockShell(
          placeRepository: placeRepository,
          locationService: locationService,
        );
      },
    );
  }
}

class _MissingConfigPage extends StatelessWidget {
  const _MissingConfigPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            context.strings.supabaseNotConfigured,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
