import '../core/api_config.dart';

class ApiClient {
  ApiClient({this.baseUrl = ApiConfig.baseUrl});

  final String baseUrl;

  /// Employee login: backend checks 12h OTP window and emails OTP if required.
  Future<Map<String, dynamic>?> loginEmployee({
    required String identifier,
    required String password,
  }) async {
    // TODO(backend): POST $baseUrl${ApiConfig.loginEndpoint}
    // Request: { "identifier": identifier, "password": password, "portal": "employee" }
    // Response: { "requiresOtp": bool, "token": "...", "user": {...} }
    return null;
  }

  /// Client login: same 12h OTP logic.
  Future<Map<String, dynamic>?> loginClient({
    required String identifier,
    required String password,
  }) async {
    // TODO(backend): POST $baseUrl${ApiConfig.clientLoginEndpoint}
    return null;
  }

  /// Verify email OTP sent by backend; backend records otpVerifiedAt = NOW().
  Future<Map<String, dynamic>?> verifyOtp({
    required String identifier,
    required String otp,
  }) async {
    // TODO(backend): POST $baseUrl${ApiConfig.verifyOtpEndpoint}
    return null;
  }

  /// Ask backend to resend email OTP.
  Future<bool> resendOtp({required String identifier}) async {
    // TODO(backend): POST $baseUrl${ApiConfig.resendOtpEndpoint}
    return true;
  }

  /// Create a new user; backend creates account and sends welcome email.
  Future<Map<String, dynamic>?> createUser({
    required String fullName,
    required String username,
    required String password,
    required String email,
    required String designation,
  }) async {
    // TODO(backend): POST $baseUrl${ApiConfig.usersEndpoint}
    // Request: { fullName, username, password, email, designation }
    // Response: { id, employeeCode, message }
    return null;
  }
}