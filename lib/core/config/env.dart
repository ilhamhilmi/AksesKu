/// Konfigurasi runtime yang dibaca dari `--dart-define`.
///
/// Isi nilai di `config/dev.json`, lalu jalankan:
/// `flutter run --dart-define-from-file=config/dev.json`
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Anon/public key lama atau publishable key baru dari Supabase Dashboard.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Web OAuth Client ID dari Google Cloud, dipakai sebagai serverClientId
  /// agar login Google native Android menerbitkan ID token untuk Supabase.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
