class ApiConfig {
  ApiConfig._();

  static const String prodUrl = 'https://ecoles.cloud-cd.com/api';
  static const String localUrl = 'http://192.168.100.235:8000/api';

  /// `--dart-define=USE_LOCAL=true` pour utiliser le serveur local.
  static const bool useLocal = bool.fromEnvironment('USE_LOCAL');

  /// `--dart-define=API_BASE_URL=...` prend la priorité sur tout.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: useLocal ? localUrl : prodUrl,
    //defaultValue: useLocal ? localUrl : prodUrl,
  );

  /// Nouvelle route sécurisée avec authentification JWT
  static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
}
