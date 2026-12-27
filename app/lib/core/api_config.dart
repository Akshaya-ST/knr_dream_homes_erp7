
class ApiConfig {
  // Backend base URL. Override with:
  // --dart-define=API_BASE_URL=http://localhost:5000/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000/api',
  );

  // Health
  static const String healthEndpoint = '/health';

  // Authentication
  static const String loginEndpoint = '/auth/login';
  static const String clientLoginEndpoint = '/auth/client-login';
  static const String verifyOtpEndpoint = '/auth/verify-otp';
  static const String resendOtpEndpoint = '/auth/resend-otp';
  static const String logoutEndpoint = '/auth/logout';
  static const String meEndpoint = '/auth/me';

  // User management
  static const String usersEndpoint = '/users';
}
