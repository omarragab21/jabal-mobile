/// Static network settings.
class NetworkConfig {
  const NetworkConfig({
    this.baseUrl = defaultBaseUrl,
    this.connectTimeout = const Duration(seconds: 25),
    this.receiveTimeout = const Duration(seconds: 25),
    this.sendTimeout = const Duration(seconds: 25),
    this.enableLogging = true,
  });

  /// The store's backend. Paths in the data sources start with `/v1/...`.
  /// Point a build somewhere else with
  /// `--dart-define=API_BASE_URL=https://example.com/api`.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend-tijara-plus-stage.be-kite.com/api',
  );

  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final bool enableLogging;
}
