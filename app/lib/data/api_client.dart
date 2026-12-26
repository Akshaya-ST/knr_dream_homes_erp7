import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({this.baseUrl = ApiConfig.baseUrl, http.Client? httpClient,
    FlutterSecureStorage? secureStorage})
      : _http = httpClient ?? http.Client(),
        _storage = secureStorage ?? const FlutterSecureStorage();

  final String baseUrl;
  final http.Client _http;
  final FlutterSecureStorage _storage;
  static const String _tokenKey = 'knr_erp_access_token';

  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Uri _uri(String endpoint, [Map<String, String>? query]) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$root$path').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _request(String method, String endpoint, {
    Map<String, dynamic>? body, Map<String, String>? query, bool authenticated = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await readToken();
      if (token == null || token.isEmpty) {
        throw ApiException('Your session has expired. Please sign in again.');
      }
      headers['Authorization'] = 'Bearer $token';
    }
    final uri = _uri(endpoint, query);
    late http.Response response;
    switch (method) {
      case 'GET': response = await _http.get(uri, headers: headers); break;
      case 'POST': response = await _http.post(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PUT': response = await _http.put(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PATCH': response = await _http.patch(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'DELETE': response = await _http.delete(uri, headers: headers); break;
      default: throw ArgumentError('Unsupported HTTP method: $method');
    }
    final decoded = response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message']?.toString() ?? decoded['error']?.toString()
          ?? 'Request failed (${response.statusCode}).';
      throw ApiException(message, statusCode: response.statusCode);
    }
    return decoded;
  }

  Map<String, dynamic> _decode(String source) {
    try {
      final value = jsonDecode(source);
      if (value is Map<String, dynamic>) return value;
      if (value is List) return {'items': value};
      return {'value': value};
    } on FormatException {
      throw ApiException('The server returned an invalid response.');
    }
  }

  Future<Map<String, dynamic>> health() => _request('GET', ApiConfig.healthEndpoint);
  Future<Map<String, dynamic>> loginEmployee({required String identifier, required String password}) =>
      _request('POST', ApiConfig.loginEndpoint, body: {'identifier': identifier, 'password': password});
  Future<Map<String, dynamic>> loginClient({required String identifier, required String password}) =>
      _request('POST', ApiConfig.clientLoginEndpoint, body: {'identifier': identifier, 'password': password});
  Future<Map<String, dynamic>> verifyOtp({required String identifier, required String otp}) =>
      _request('POST', ApiConfig.verifyOtpEndpoint, body: {'identifier': identifier, 'otp': otp});
  Future<bool> resendOtp({required String identifier}) async =>
      (await _request('POST', ApiConfig.resendOtpEndpoint, body: {'identifier': identifier}))['sent'] == true;
  Future<Map<String, dynamic>> currentUser() => _request('GET', ApiConfig.meEndpoint, authenticated: true);

  Future<void> logout() async {
    try { await _request('POST', ApiConfig.logoutEndpoint, authenticated: true); }
    finally { await clearToken(); }
  }

  Future<List<Map<String, dynamic>>> listUsers() async {
    final result = await _request('GET', ApiConfig.usersEndpoint, authenticated: true);
    final items = result['items'];
    if (items is! List) return const [];
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> createUser({
    required String fullName, required String username, required String password,
    required String email, required String designation, required String role,
    String? mobile, String? department, String? employeeCode,
  }) => _request('POST', ApiConfig.usersEndpoint, authenticated: true, body: {
    'fullName': fullName, 'username': username, 'password': password,
    'email': email, 'designation': designation, 'role': role, 'mfaEnabled': true,
    if (mobile != null) 'mobile': mobile,
    if (department != null) 'department': department,
    if (employeeCode != null) 'employeeCode': employeeCode,
  });

  Future<Map<String, dynamic>> updateUser(String id, Map<String, dynamic> changes) =>
      _request('PUT', '${ApiConfig.usersEndpoint}/$id', authenticated: true, body: changes);
  Future<Map<String, dynamic>> setUserActive(String id, bool active) =>
      _request('PATCH', '${ApiConfig.usersEndpoint}/$id/active',
          authenticated: true, body: {'active': active});
}
