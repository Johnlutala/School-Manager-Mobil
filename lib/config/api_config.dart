class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ecoles.cloud-cd.com/api',
  );

  static Uri loginUri() => Uri.parse('$baseUrl/login');
}
