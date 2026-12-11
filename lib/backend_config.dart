/// Central place for the backend origin used by the new AI/payment features.
///
/// The default matches the existing `sim-db-backend.vercel.app` deployment.
/// Override it for local development with:
///
///   flutter run --dart-define=SIM_BACKEND_URL=http://10.0.2.2:3001
class BackendConfig {
  BackendConfig._();

  static const String _rawBaseUrl = String.fromEnvironment(
    'SIM_BACKEND_URL',
    defaultValue: 'https://sim-db-backend.vercel.app',
  );

  /// Normalized base URL (no trailing slash) so callers can safely
  /// interpolate `'$baseUrl/api/...'`.
  static final String baseUrl = _rawBaseUrl.endsWith('/')
      ? _rawBaseUrl.substring(0, _rawBaseUrl.length - 1)
      : _rawBaseUrl;

  static Uri uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }
}
