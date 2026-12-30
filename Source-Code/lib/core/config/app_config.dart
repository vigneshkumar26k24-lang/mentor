/// Supported runtime environments for Mentorio.
enum AppEnvironment {
  development,
  staging,
  production,
}

/// Immutable runtime configuration injected at startup.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.apiBaseUrl,
    this.enableLogging = true,
  });

  factory AppConfig.development() {
    return const AppConfig(
      environment: AppEnvironment.development,
      appName: 'Mentorio',
      apiBaseUrl: 'https://dev-api.mentorio.example/v1',
      enableLogging: true,
    );
  }

  factory AppConfig.production() {
    return const AppConfig(
      environment: AppEnvironment.production,
      appName: 'Mentorio',
      apiBaseUrl: 'https://api.mentorio.example/v1',
      enableLogging: false,
    );
  }

  final AppEnvironment environment;
  final String appName;
  final String apiBaseUrl;
  final bool enableLogging;

  bool get isProduction => environment == AppEnvironment.production;
}
