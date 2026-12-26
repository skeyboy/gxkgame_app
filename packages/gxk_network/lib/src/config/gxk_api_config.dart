/// Endpoint configuration for the gxkgame API.
///
/// The base URL can be overridden at build time:
/// `--dart-define=GXK_API_BASE_URL=https://gxkgame.com/api`.
class GxkApiConfig {
  const GxkApiConfig({
    this.baseUrl = defaultBaseUrl,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 30),
  });

  static const String defaultBaseUrl = String.fromEnvironment(
    'GXK_API_BASE_URL',
    defaultValue: 'https://gxkgame.com/api',
  );

  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
}
