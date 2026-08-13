// ============================================================================
// config.dart
// ----------------------------------------------------------------------------
// App-wide configuration. The API base URL can be overridden at build time:
//
//   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080   (Android emu)
//   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8080  (device)
//
// Defaults to localhost, which works for desktop apps and web.
// ============================================================================

class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
}
