class AppConfig {
  // Android emulator: http://10.0.2.2:8000
  // Physical device: use your computer's LAN IP during local testing.
  // Production: use your HTTPS API domain.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
