class ApiConfig {
  ApiConfig._();

  // Choisir le serveur ici
  static const bool useLocal = true;
  static const String localUrl = 'http://192.168.100.235:8000/api';
  static const String prodUrl = 'https://ecoles.cloud-cd.com/api';
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: useLocal ? localUrl : prodUrl,
  );
  static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
}