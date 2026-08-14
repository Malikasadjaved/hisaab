/// Supabase connection, injected at build time.
///
///   flutter run   -d chrome --dart-define-from-file=.env
///   flutter build apk --release --dart-define-from-file=.env
///
/// Key names match the voter app's .env so one format works for both.
class Env {
  static const supabaseUrl = String.fromEnvironment('project_URL');
  static const supabaseAnonKey = String.fromEnvironment('anon_public');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Synthetic email domain — see PhoneUtils.toEmail.
  /// Changing this invalidates every existing login, so it is fixed for good
  /// once real users exist.
  static const authEmailDomain = 'hisaab.pk';
}
