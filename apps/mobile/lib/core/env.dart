class EnvConfig {
  /// Override at build/run time via:
  /// flutter run --dart-define=API_BASE_URL=https://unipulse-edge-api.workers.dev
  /// For USB debugging with `adb reverse tcp:8787 tcp:8787`, default localhost works directly!
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8787',
  );

  /// Cloudflare Turnstile site key (invisible / managed widget on webview or Play Integrity attest)
  static const String turnstileSiteKey = String.fromEnvironment(
    'TURNSTILE_SITE_KEY',
    defaultValue: '1x00000000000000000000AA',
  );
}
