import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_preferences.dart';
import 'core/config/env.dart';
import 'core/data/place_repository.dart';
import 'core/location/location_service.dart';
import 'design_system/app_theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/onboarding/onboarding_page.dart';
import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PlaceRepository? placeRepository;
  SupabaseClient? client;
  if (Env.hasSupabaseConfig) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    client = Supabase.instance.client;
    placeRepository = SupabasePlaceRepository(client);
  }

  final preferences = AppPreferences(await SharedPreferences.getInstance());
  if (client?.auth.currentSession != null &&
      preferences.onboardingStep != OnboardingStep.complete) {
    await preferences.setOnboardingStep(OnboardingStep.complete);
  }
  runApp(
    RangkulApp(
      placeRepository: placeRepository,
      client: client,
      preferences: preferences,
    ),
  );
}

class RangkulApp extends StatefulWidget {
  const RangkulApp({
    super.key,
    this.placeRepository,
    this.client,
    this.preferences,
    this.locationService,
  });

  final PlaceRepository? placeRepository;
  final SupabaseClient? client;
  final AppPreferences? preferences;
  final LocationService? locationService;

  @override
  State<RangkulApp> createState() => _RangkulAppState();
}

class _RangkulAppState extends State<RangkulApp> {
  late final _preferences = widget.preferences ?? AppPreferences();

  @override
  void dispose() {
    if (widget.preferences == null) _preferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPreferencesScope(
      preferences: _preferences,
      child: Builder(
        builder: (context) {
          final preferences = AppPreferences.of(context)!;
          return MaterialApp(
            title: 'AksesKu',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: preferences.dark ? ThemeMode.dark : ThemeMode.light,
            themeAnimationStyle: AnimationStyle.noAnimation,
            locale: Locale(preferences.language),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationDelegates,
            home: preferences.onboardingStep == OnboardingStep.complete
                ? AuthGate(
                    placeRepository: widget.placeRepository,
                    client: widget.client,
                    locationService: widget.locationService,
                  )
                : OnboardingPage(locationService: widget.locationService),
          );
        },
      ),
    );
  }
}
