class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'localhost:3000',
  );
  static const product = '/products';
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const profile = '/auth/profile';
  static const orders = '/orders';
  static const checkPayment = '/payments/check';
  static const confirmPayment = '/payments/confirm';

  static Uri uri(String path, [Map<String, dynamic>? queryParameters]) {
    final host = baseUrl;
    final isLocal = host.contains('localhost') ||
        host.startsWith('10.') ||
        host.startsWith('192.') ||
        host.startsWith('127.0.0.1');
    return isLocal
        ? Uri.http(host, path, queryParameters)
        : Uri.https(host, path, queryParameters);
  }
}
