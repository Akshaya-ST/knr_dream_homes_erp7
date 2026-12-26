class ApiConfig {
  /// Override per target with --dart-define=API_BASE_URL=...
  /// Chrome local development: http://localhost:5000/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000/api',
  );

  static const String loginEndpoint = '/auth/login';
  static const String clientLoginEndpoint = '/auth/client-login';
  static const String verifyOtpEndpoint = '/auth/verify-otp';
  static const String resendOtpEndpoint = '/auth/resend-otp';
  static const String logoutEndpoint = '/auth/logout';
  static const String meEndpoint = '/auth/me';
  static const String usersEndpoint = '/users';
  static const String healthEndpoint = '/health';
}
