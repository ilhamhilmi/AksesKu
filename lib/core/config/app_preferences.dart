import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  AppPreferences([this._store])
    : _dark = _store?.getBool('dark_mode') ?? false,
      _language = _store?.getString('app_language') == 'en' ? 'en' : 'id',
      _voiceLanguage = _store?.getString('voice_language') == 'en'
          ? 'en'
          : 'id';

  final SharedPreferences? _store;
  bool _dark;
  String _language;
  String _voiceLanguage;

  bool get dark => _dark;
  String get language => _language;
  String get voiceLanguage => _voiceLanguage;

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
