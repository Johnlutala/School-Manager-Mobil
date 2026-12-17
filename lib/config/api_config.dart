class ApiConfig {
  ApiConfig._();

  // false = serveur production
  // true  = serveur local
  static const bool useLocal = true;

  static const String localUrl = 'http://192.168.100.235:8000/api';
  static const String prodUrl = 'https://ecoles.cloud-cd.com/api';

  static const String baseUrl = useLocal ? localUrl : prodUrl;
  static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
  
}
