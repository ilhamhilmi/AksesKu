import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'browse_location.dart';

enum OnboardingStep { welcome, appearance, location, complete }

class AppPreferences extends ChangeNotifier {
  AppPreferences([this._store])
    : _dark = _store?.getBool('dark_mode') ?? false,
      _language = _store?.getString('app_language') == 'en' ? 'en' : 'id',
      _voiceLanguage = _store?.getString('voice_language') == 'en'
          ? 'en'
          : 'id',
      _onboardingStep =
          OnboardingStep.values.asNameMap()[_store?.getString(
            'onboarding_step',
          )] ??
          OnboardingStep.welcome,
      _browseLocation = BrowseLocation.fromStorage(
        _store?.getStringList('browse_location'),
      );

  final SharedPreferences? _store;
  bool _dark;
  String _language;
  String _voiceLanguage;
  OnboardingStep _onboardingStep;
  BrowseLocation _browseLocation;

  bool get dark => _dark;
  String get language => _language;
  String get voiceLanguage => _voiceLanguage;
  OnboardingStep get onboardingStep => _onboardingStep;
  BrowseLocation get browseLocation => _browseLocation;

  Future<void> setOnboardingStep(OnboardingStep step) async {
    _onboardingStep = step;
    notifyListeners();
    await _store?.setString('onboarding_step', step.name);
  }

  Future<void> setBrowseLocation(BrowseLocation location) async {
    _browseLocation = location;
    notifyListeners();
    await _store?.setStringList('browse_location', location.toStorage());
  }

  Future<void> setDark(bool value) async {
    _dark = value;
    notifyListeners();
    await _store?.setBool('dark_mode', value);
  }

  Future<void> setLanguage(String value) async {
    _language = value;
    notifyListeners();
    await _store?.setString('app_language', value);
  }

  Future<void> setVoiceLanguage(String value) async {
    _voiceLanguage = value;
    notifyListeners();
    await _store?.setString('voice_language', value);
  }

  static AppPreferences? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppPreferencesScope>()
      ?.notifier;
}

class AppPreferencesScope extends InheritedNotifier<AppPreferences> {
  const AppPreferencesScope({
    super.key,
    required AppPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);
}
