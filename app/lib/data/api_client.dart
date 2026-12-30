import 'dart:typed_data';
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
  ApiClient(
      {this.baseUrl = ApiConfig.baseUrl,
      http.Client? httpClient,
      FlutterSecureStorage? secureStorage})
      : _http = httpClient ?? http.Client(),
        _storage = secureStorage ?? const FlutterSecureStorage();

  final String baseUrl;
  final http.Client _http;
  final FlutterSecureStorage _storage;
  static const String _tokenKey = 'knr_erp_access_token';

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);
  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Uri _uri(String endpoint, [Map<String, String>? query]) {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$root$path').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool authenticated = false,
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
      case 'GET':
        response = await _http.get(uri, headers: headers);
        break;
      case 'POST':
        response = await _http.post(uri,
            headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PUT':
        response = await _http.put(uri,
            headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PATCH':
        response = await _http.patch(uri,
            headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'DELETE':
        response = await _http.delete(uri, headers: headers);
        break;
      default:
        throw ArgumentError('Unsupported HTTP method: $method');
    }
    final decoded =
        response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message']?.toString() ??
          decoded['error']?.toString() ??
          'Request failed (${response.statusCode}).';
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

  Future<Map<String, dynamic>> health() =>
      _request('GET', ApiConfig.healthEndpoint);
  Future<Map<String, dynamic>> loginEmployee(
          {required String identifier, required String password}) =>
      _request('POST', ApiConfig.loginEndpoint,
          body: {'identifier': identifier, 'password': password});
  Future<Map<String, dynamic>> loginClient(
          {required String identifier, required String password}) =>
      _request('POST', ApiConfig.clientLoginEndpoint,
          body: {'identifier': identifier, 'password': password});
  Future<Map<String, dynamic>> verifyOtp(
          {required String identifier, required String otp}) =>
      _request('POST', ApiConfig.verifyOtpEndpoint,
          body: {'identifier': identifier, 'otp': otp});
  Future<bool> resendOtp({required String identifier}) async =>
      (await _request('POST', ApiConfig.resendOtpEndpoint,
          body: {'identifier': identifier}))['sent'] ==
      true;
  Future<Map<String, dynamic>> currentUser() =>
      _request('GET', ApiConfig.meEndpoint, authenticated: true);

  Future<void> logout() async {
    try {
      await _request('POST', ApiConfig.logoutEndpoint, authenticated: true);
    } finally {
      await clearToken();
    }
  }

  Future<List<Map<String, dynamic>>> listUsers() async {
    final result =
        await _request('GET', ApiConfig.usersEndpoint, authenticated: true);
    final items = result['items'];
    if (items is! List) return const [];
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> createUser({
    required String fullName,
    required String username,
    required String password,
    required String email,
    required String designation,
    required String role,
    String? mobile,
    String? department,
    String? employeeCode,
  }) =>
      _request('POST', ApiConfig.usersEndpoint, authenticated: true, body: {
        'fullName': fullName,
        'username': username,
        'password': password,
        'email': email,
        'designation': designation,
        'role': role,
        'mfaEnabled': true,
        if (mobile != null) 'mobile': mobile,
        if (department != null) 'department': department,
        if (employeeCode != null) 'employeeCode': employeeCode,
      });

  Future<Map<String, dynamic>> updateUser(
          String id, Map<String, dynamic> changes) =>
      _request('PUT', '${ApiConfig.usersEndpoint}/$id',
          authenticated: true, body: changes);
  Future<Map<String, dynamic>> updateUserRole(String id, String role) =>
      _request('PATCH', '${ApiConfig.usersEndpoint}/$id/role',
          authenticated: true, body: {'role': role});
  Future<Map<String, dynamic>> getUserPermissions(String id) =>
      _request('GET', '${ApiConfig.usersEndpoint}/$id/permissions',
          authenticated: true);

  Future<Map<String, dynamic>> setUserActive(String id, bool active) =>
      _request('PATCH', '${ApiConfig.usersEndpoint}/$id/active',
          authenticated: true, body: {'active': active});

  Future<Map<String, dynamic>> updateOwnProfile(
          String id, Map<String, dynamic> changes) =>
      _request('PUT', '${ApiConfig.usersEndpoint}/$id',
          authenticated: true, body: changes);

  Future<void> changeOwnPassword({
    required String id,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request('PATCH', '${ApiConfig.usersEndpoint}/$id/password',
        authenticated: true,
        body: {'currentPassword': currentPassword, 'newPassword': newPassword});
  }

  // ---- Project management -------------------------------------------------
  Future<List<Map<String, dynamic>>> listProjects() async =>
      (await _request('GET', '/projects', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<List<Map<String, dynamic>>> listMyProjects() async =>
      (await _request('GET', '/projects/mine', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> getProject(String id) =>
      _request('GET', '/projects/$id', authenticated: true);
  Future<Map<String, dynamic>> createProject(Map<String, dynamic> data) =>
      _request('POST', '/projects', body: data, authenticated: true);
  Future<Map<String, dynamic>> updateProject(
          String id, Map<String, dynamic> data) =>
      _request('PUT', '/projects/$id', body: data, authenticated: true);
  Future<List<Map<String, dynamic>>> listProjectDocuments(String id) async =>
      (await _request('GET', '/projects/$id/documents',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  Future<List<Map<String, dynamic>>> listProjectDocumentVersions(
      String projectId, int documentId) async =>
      (await _request('GET',
              '/projects/$projectId/documents/$documentId/versions',
              authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];

  Future<List<Map<String, dynamic>>> listProjectActivity(String id) async =>
      (await _request('GET', '/projects/$id/activity',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  Future<List<Map<String, dynamic>>> listProjectMessages(String id) async =>
      (await _request('GET', '/projects/$id/messages',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  Future<Map<String, dynamic>> sendProjectMessage(String id, String message) =>
      _request('POST', '/projects/$id/messages',
          body: {'message': message}, authenticated: true);

  Future<Uint8List> downloadProjectDocument(
      String projectId, int documentId) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final response = await _http.get(
      _uri('/projects/$projectId/documents/$documentId/download'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Document download failed (${response.statusCode}).';
      try {
        final decoded = _decode(response.body);
        message = decoded['message']?.toString() ?? message;
      } catch (_) {}
      throw ApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> uploadProjectDocument({
    required String projectId,
    required Uint8List bytes,
    required String fileName,
    required String category,
    String? stageTag,
    int? previousDocumentId,
  }) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final request = http.MultipartRequest(
      'POST',
      _uri('/projects/$projectId/documents/upload'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['category'] = category;
    if (stageTag != null && stageTag.trim().isNotEmpty) {
      request.fields['stageTag'] = stageTag.trim();
    }
    if (previousDocumentId != null) {
      request.fields['previousDocumentId'] = previousDocumentId.toString();
    }
    request.files
        .add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await _http.send(request);
    final response = await http.Response.fromStream(streamed);
    final decoded =
        response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded['message']?.toString() ??
            'Document upload failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<List<Map<String, dynamic>>> listProjectDocumentApprovals(String projectId, int documentId) async =>
      (await _request('GET', '/projects/$projectId/documents/$documentId/approvals',
          authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> submitProjectDocumentForApproval(String projectId, int documentId) =>
      _request('POST', '/projects/$projectId/documents/$documentId/approvals',
          authenticated: true);
  Future<Map<String, dynamic>> reviewProjectDocumentApproval(
          String projectId, int documentId, int approvalId, String decision, String remarks) =>
      _request('PATCH', '/projects/$projectId/documents/$documentId/approvals/$approvalId',
          authenticated: true, body: {'decision': decision, 'remarks': remarks});

  Future<List<Map<String, dynamic>>> listProjectStages(String id) async =>
      (await _request('GET', '/projects/$id/stages',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> updateProjectStage(
          String id, int stage, Map<String, dynamic> data) =>
      _request('PUT', '/projects/$id/stages/$stage',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> assignProjectUser(String id, String userId) =>
      _request('POST', '/projects/$id/assignments',
          body: {'userId': userId}, authenticated: true);
  Future<void> removeProjectUser(String projectId, String userId) async {
    await _request('DELETE', '/projects/$projectId/assignments/$userId',
        authenticated: true);
  }

  Future<List<Map<String, dynamic>>> listProjectResourceAllocations(String id) async =>
      (await _request('GET', '/projects/$id/resource-allocations', authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> createProjectResourceAllocation(String id, Map<String, dynamic> data) =>
      _request('POST', '/projects/$id/resource-allocations', body: data, authenticated: true);
  Future<Map<String, dynamic>> updateProjectResourceAllocation(String id, int allocationId, Map<String, dynamic> data) =>
      _request('PUT', '/projects/$id/resource-allocations/$allocationId', body: data, authenticated: true);
  Future<void> deleteProjectResourceAllocation(String id, int allocationId) async {
    await _request('DELETE', '/projects/$id/resource-allocations/$allocationId', authenticated: true);
  }

  Future<List<Map<String, dynamic>>> listProjectRisks(String id) async =>
      (await _request('GET', '/projects/$id/risks', authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> createProjectRisk(String id, Map<String, dynamic> data) =>
      _request('POST', '/projects/$id/risks', body: data, authenticated: true);
  Future<Map<String, dynamic>> updateProjectRisk(String id, int riskId, Map<String, dynamic> data) =>
      _request('PUT', '/projects/$id/risks/$riskId', body: data, authenticated: true);
  Future<void> deleteProjectRisk(String id, int riskId) async {
    await _request('DELETE', '/projects/$id/risks/$riskId', authenticated: true);
  }

  Future<List<Map<String, dynamic>>> listProjectAssignments(String id) async =>
      (await _request('GET', '/projects/$id/assignments',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  // ---- Tasks --------------------------------------------------------------
  Future<List<Map<String, dynamic>>> listTasks() async =>
      (await _request('GET', '/tasks', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> data) =>
      _request('POST', '/tasks', body: data, authenticated: true);
  Future<Map<String, dynamic>> setTaskDone(int id, bool done) =>
      _request('PATCH', '/tasks/$id/done',
          body: {'done': done}, authenticated: true);
  Future<Map<String, dynamic>> updateTask(
          int id, Map<String, dynamic> changes) =>
      _request('PATCH', '/tasks/$id', body: changes, authenticated: true);
  Future<Map<String, dynamic>> listTaskDependencies(int id) =>
      _request('GET', '/tasks/$id/dependencies', authenticated: true);
  Future<Map<String, dynamic>> addTaskDependency(int id, int dependsOnTaskId) =>
      _request('POST', '/tasks/$id/dependencies',
          body: {'dependsOnTaskId': dependsOnTaskId}, authenticated: true);
  Future<void> removeTaskDependency(int id, int dependencyId) async {
    await _request('DELETE', '/tasks/$id/dependencies/$dependencyId',
        authenticated: true);
  }
  Future<List<Map<String, dynamic>>> listProjectMilestones(String projectId) async =>
      (await _request('GET', '/projects/$projectId/milestones',
          authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> createProjectMilestone(
          String projectId, Map<String, dynamic> data) =>
      _request('POST', '/projects/$projectId/milestones',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> updateProjectMilestone(
          String projectId, int milestoneId, Map<String, dynamic> data) =>
      _request('PUT', '/projects/$projectId/milestones/$milestoneId',
          body: data, authenticated: true);
  Future<void> deleteProjectMilestone(String projectId, int milestoneId) async {
    await _request('DELETE', '/projects/$projectId/milestones/$milestoneId',
        authenticated: true);
  }
  Future<Map<String, dynamic>> listProjectDependencies(String projectId) =>
      _request('GET', '/projects/$projectId/dependencies',
          authenticated: true);
  Future<Map<String, dynamic>> submitTaskForReview(int id) =>
      _request('POST', '/tasks/$id/submit-review', authenticated: true);
  Future<Map<String, dynamic>> reviewTask(
          int id, String decision, String remarks) =>
      _request('PATCH', '/tasks/$id/review',
          body: {'decision': decision, 'remarks': remarks},
          authenticated: true);
  Future<List<Map<String, dynamic>>> listTaskProgress(int id) async =>
      (await _request('GET', '/tasks/$id/progress',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> updateTaskProgress(
          int id, int progressPercent, String note) =>
      _request('POST', '/tasks/$id/progress',
          body: {'progressPercent': progressPercent, 'note': note},
          authenticated: true);
  Future<Map<String, dynamic>> listTaskWorklogs(int id) =>
      _request('GET', '/tasks/$id/worklogs', authenticated: true);
  Future<Map<String, dynamic>> createTaskWorklog({
    required int taskId,
    required DateTime workDate,
    required double hours,
    required String description,
  }) =>
      _request('POST', '/tasks/$taskId/worklogs',
          body: {
            'workDate': workDate.toIso8601String().split('T').first,
            'hours': hours,
            'description': description,
          },
          authenticated: true);
  Future<Map<String, dynamic>> listMyWorklogs({
    required DateTime from,
    required DateTime to,
  }) =>
      _request('GET', '/worklogs/me',
          query: {
            'from': from.toIso8601String().split('T').first,
            'to': to.toIso8601String().split('T').first,
          },
          authenticated: true);
  Future<Map<String, dynamic>> getProjectWorklogReport(
    String projectId, {
    required DateTime from,
    required DateTime to,
  }) =>
      _request('GET', '/projects/$projectId/worklogs/report',
          query: {
            'from': from.toIso8601String().split('T').first,
            'to': to.toIso8601String().split('T').first,
          },
          authenticated: true);
  Future<Map<String, dynamic>> getMyPerformance({
    required DateTime from,
    required DateTime to,
  }) =>
      _request('GET', '/performance/me',
          query: {
            'from': from.toIso8601String().split('T').first,
            'to': to.toIso8601String().split('T').first,
          },
          authenticated: true);
  Future<Map<String, dynamic>> getEmployeePerformance({
    required DateTime from,
    required DateTime to,
  }) =>
      _request('GET', '/performance/employees',
          query: {
            'from': from.toIso8601String().split('T').first,
            'to': to.toIso8601String().split('T').first,
          },
          authenticated: true);
  Future<List<Map<String, dynamic>>> listTaskComments(int id) async =>
      (await _request('GET', '/tasks/$id/comments',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> postTaskComment(int id, String message) =>
      _request('POST', '/tasks/$id/comments',
          body: {'message': message}, authenticated: true);
  Future<List<Map<String, dynamic>>> listTaskAttachments(int id) async =>
      (await _request('GET', '/tasks/$id/attachments',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  Future<Map<String, dynamic>> uploadTaskAttachment({
    required int taskId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final request =
        http.MultipartRequest('POST', _uri('/tasks/$taskId/attachments'));
    request.headers['Authorization'] = 'Bearer $token';
    request.files
        .add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await _http.send(request);
    final response = await http.Response.fromStream(streamed);
    final decoded =
        response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded['message']?.toString() ??
            'Task attachment upload failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<Uint8List> downloadTaskAttachment(int taskId, int attachmentId) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final response = await _http.get(
      _uri('/tasks/$taskId/attachments/$attachmentId/download'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message =
          'Task attachment download failed (${response.statusCode}).';
      try {
        final decoded = _decode(response.body);
        message = decoded['message']?.toString() ?? message;
      } catch (_) {}
      throw ApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  // ---- Finance ------------------------------------------------------------
  Future<List<Map<String, dynamic>>> listFinanceTransactions(
          {String? projectId}) async =>
      (await _request('GET', '/finance/transactions',
              query: projectId == null ? null : {'projectId': projectId},
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> createFinanceTransaction(
          Map<String, dynamic> data) =>
      _request('POST', '/finance/transactions',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> getProjectBudgetForecast(String id) =>
      _request('GET', '/finance/projects/$id/budget-forecast', authenticated: true);
  Future<List<Map<String, dynamic>>> listProjectCostItems(String id) async =>
      (await _request('GET', '/finance/projects/$id/cost-items',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> saveProjectCostItem(
          String id, Map<String, dynamic> data) =>
      _request('POST', '/finance/projects/$id/cost-items',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> updateProjectCostItem(
          String id, int itemId, Map<String, dynamic> data) =>
      _request('PUT', '/finance/projects/$id/cost-items/$itemId',
          body: data, authenticated: true);
  Future<List<Map<String, dynamic>>> listProjectVariations(String id) async =>
      (await _request('GET', '/finance/projects/$id/variations',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> saveProjectVariation(
          String id, Map<String, dynamic> data) =>
      _request('POST', '/finance/projects/$id/variations',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> getProjectFinancialClosure(String id) =>
      _request('GET', '/finance/projects/$id/closure', authenticated: true);
  Future<Map<String, dynamic>> saveProjectFinancialClosure(
          String id, Map<String, dynamic> data) =>
      _request('PUT', '/finance/projects/$id/closure',
          body: data, authenticated: true);

  // ---- Materials, inventory and labour -----------------------------------
  Future<List<Map<String, dynamic>>> _projectCollection(String path) async =>
      (await _request('GET', path, authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> _saveProjectCollection(
          String path, Map<String, dynamic> data) =>
      _request('POST', path, body: data, authenticated: true);
  Future<List<Map<String, dynamic>>> listMaterialPlans(String id) =>
      _projectCollection('/materials/projects/$id/plans');
  Future<Map<String, dynamic>> saveMaterialPlan(
          String id, Map<String, dynamic> data) =>
      _saveProjectCollection('/materials/projects/$id/plans', data);
  Future<List<Map<String, dynamic>>> listGoodsReceipts(String id) =>
      _projectCollection('/materials/projects/$id/grns');
  Future<Map<String, dynamic>> saveGoodsReceipt(
          String id, Map<String, dynamic> data) =>
      _saveProjectCollection('/materials/projects/$id/grns', data);
  Future<List<Map<String, dynamic>>> listMaterialIssues(String id) =>
      _projectCollection('/materials/projects/$id/issues');
  Future<Map<String, dynamic>> saveMaterialIssue(
          String id, Map<String, dynamic> data) =>
      _saveProjectCollection('/materials/projects/$id/issues', data);
  Future<List<Map<String, dynamic>>> listLabourRecords(String id) =>
      _projectCollection('/materials/projects/$id/labour');
  Future<Map<String, dynamic>> saveLabourRecord(
          String id, Map<String, dynamic> data) =>
      _saveProjectCollection('/materials/projects/$id/labour', data);

  // ---- HR attendance and leave --------------------------------------------
  Future<List<Map<String, dynamic>>> listHrAttendance(DateTime date) async =>
      (await _request('GET', '/hr/attendance',
              query: {'date': date.toIso8601String().substring(0, 10)},
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<List<Map<String, dynamic>>> listHrAttendanceRange(
          DateTime from, DateTime to) async =>
      (await _request('GET', '/hr/attendance/report',
              query: {
                'from': from.toIso8601String().substring(0, 10),
                'to': to.toIso8601String().substring(0, 10),
              },
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> markHrAttendance(Map<String, dynamic> data) =>
      _request('POST', '/hr/attendance', body: data, authenticated: true);
  Future<List<Map<String, dynamic>>> listMyAttendance(
          DateTime from, DateTime to) async =>
      (await _request('GET', '/hr/attendance/me',
              query: {
                'from': from.toIso8601String().substring(0, 10),
                'to': to.toIso8601String().substring(0, 10),
              },
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<List<Map<String, dynamic>>> listAttendanceRegularizationRequests() async =>
      (await _request('GET', '/hr/attendance/regularization',
              authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> submitAttendanceRegularization(Map<String, dynamic> data) =>
      _request('POST', '/hr/attendance/regularization', body: data, authenticated: true);
  Future<Map<String, dynamic>> decideAttendanceRegularization(
          String id, String status, String remarks) =>
      _request('PATCH', '/hr/attendance/regularization/$id/decision',
          body: {'status': status, 'remarks': remarks}, authenticated: true);

  Future<List<Map<String, dynamic>>> listLeaveBalances({int? year}) async =>
      (await _request('GET', '/hr/leave-balances',
              query: year == null ? null : {'year': '$year'},
              authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<List<Map<String, dynamic>>> listLeaveBalanceTransactions({int? year}) async =>
      (await _request('GET', '/hr/leave-balances/transactions',
              query: year == null ? null : {'year': '$year'},
              authenticated: true))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> saveLeaveBalance(Map<String, dynamic> data) =>
      _request('PATCH', '/hr/leave-balances', body: data, authenticated: true);

  Future<List<Map<String, dynamic>>> listLeaveRequests() async =>
      (await _request('GET', '/hr/leave-requests',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> applyLeaveRequest(Map<String, dynamic> data) =>
      _request('POST', '/hr/leave-requests', body: data, authenticated: true);
  Future<Map<String, dynamic>> decideLeaveRequest(
          String id, String status, String reason) =>
      _request('PATCH', '/hr/leave-requests/$id/decision',
          body: {'status': status, 'reason': reason}, authenticated: true);

  // ---- Approvals ----------------------------------------------------------
  Future<List<Map<String, dynamic>>> listApprovals({String? status}) async =>
      (await _request('GET', '/approvals',
              query: status == null ? null : {'status': status},
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> createApproval(Map<String, dynamic> data) =>
      _request('POST', '/approvals', body: data, authenticated: true);
  Future<Map<String, dynamic>> respondToApproval(
          String id, String status, String reason) =>
      _request('PATCH', '/approvals/$id',
          body: {'status': status, 'reason': reason}, authenticated: true);

  // ---- Quality and site records ------------------------------------------
  Future<List<Map<String, dynamic>>> listQualityRecords(
          String projectId, String kind) =>
      _projectCollection('/quality/projects/$projectId/$kind');
  Future<Map<String, dynamic>> saveQualityRecord(
          String projectId, String kind, Map<String, dynamic> data) =>
      _saveProjectCollection('/quality/projects/$projectId/$kind', data);
  Future<Map<String, dynamic>> getHandoverChecklist(String projectId) =>
      _request('GET', '/quality/projects/$projectId/handover',
          authenticated: true);
  Future<Map<String, dynamic>> saveHandoverChecklist(
          String projectId, Map<String, dynamic> data) =>
      _request('PUT', '/quality/projects/$projectId/handover',
          body: data, authenticated: true);

  // ---- Notifications, audit and reports ----------------------------------
  Future<List<Map<String, dynamic>>> listNotifications() async =>
      (await _request('GET', '/notifications', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];
  Future<Map<String, dynamic>> markNotificationRead(int id) =>
      _request('PATCH', '/notifications/$id/read', authenticated: true);
  Future<List<Map<String, dynamic>>> listAuditLogs({bool mine = false}) async =>
      (await _request('GET', mine ? '/audit/me' : '/audit',
              authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ??
      [];

  // ---- Timesheet approval and project reports -----------------------------
  Future<List<Map<String, dynamic>>> listMyTimesheets() async =>
      (await _request('GET', '/timesheets/me', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> submitTimesheet({
    required String projectId, required DateTime from, required DateTime to,
  }) => _request('POST', '/timesheets/submit', authenticated: true, body: {
        'projectId': projectId,
        'from': from.toIso8601String().substring(0, 10),
        'to': to.toIso8601String().substring(0, 10),
      });
  Future<List<Map<String, dynamic>>> listProjectTimesheets(String projectId,
          {bool pendingOnly = false}) async =>
      (await _request('GET', pendingOnly
          ? '/projects/$projectId/timesheets/pending'
          : '/projects/$projectId/timesheets', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> reviewTimesheet(
          int id, String status, String remarks) =>
      _request('PATCH', '/timesheets/$id/review', authenticated: true,
          body: {'status': status, 'remarks': remarks});
  Future<Map<String, dynamic>> getProjectReport(String projectId,
          {DateTime? from, DateTime? to}) =>
      _request('GET', '/projects/$projectId/reports/summary',
          authenticated: true,
          query: {
            if (from != null) 'from': from.toIso8601String().substring(0, 10),
            if (to != null) 'to': to.toIso8601String().substring(0, 10),
          });

  // ---- HR shifts, payroll and employee documents -------------------------
  Future<List<Map<String, dynamic>>> listEmployeeOnboarding() async =>
      (await _request('GET', '/hr/onboarding', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ?? [];

  Future<Map<String, dynamic>> saveEmployeeOnboarding(
          String userId, Map<String, dynamic> data) =>
      _request('PATCH', '/hr/onboarding/$userId',
          body: data, authenticated: true);

  Future<List<Map<String, dynamic>>> listHrShifts(DateTime from, DateTime to) async =>
      (await _request('GET', '/hr/shifts', authenticated: true, query: {
        'from': from.toIso8601String().substring(0, 10),
        'to': to.toIso8601String().substring(0, 10),
      }))['items']?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> createHrShift(Map<String, dynamic> data) =>
      _request('POST', '/hr/shifts', body: data, authenticated: true);
  Future<void> deleteHrShift(int id) async {
    await _request('DELETE', '/hr/shifts/$id', authenticated: true);
  }

  Future<List<Map<String, dynamic>>> listEmployeePayroll() async =>
      (await _request('GET', '/hr/payroll', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ?? [];
  Future<List<Map<String, dynamic>>> listEmployeeSalaryStructures() async =>
      (await _request('GET', '/hr/salary-structures', authenticated: true))['items']
          ?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> saveEmployeeSalaryStructure(
          String userId, Map<String, dynamic> data) =>
      _request('PUT', '/hr/salary-structures/$userId',
          body: data, authenticated: true);
  Future<Map<String, dynamic>> generateEmployeePayroll(Map<String, dynamic> data) =>
      _request('POST', '/hr/payroll/generate', body: data, authenticated: true);
  Future<Map<String, dynamic>> getEmployeePayslip(int id) =>
      _request('GET', '/hr/payroll/$id/payslip', authenticated: true);

  Future<Map<String, dynamic>> createEmployeePayroll(Map<String, dynamic> data) =>
      _request('POST', '/hr/payroll', body: data, authenticated: true);
  Future<Map<String, dynamic>> updateEmployeePayrollStatus(int id, String status) =>
      _request('PATCH', '/hr/payroll/$id/status',
          body: {'status': status}, authenticated: true);

  Future<List<Map<String, dynamic>>> listEmployeeDocuments({String? userId}) async =>
      (await _request('GET', '/hr/documents', authenticated: true,
          query: userId == null ? null : {'userId': userId}))['items']
          ?.cast<Map<String, dynamic>>() ?? [];
  Future<Map<String, dynamic>> uploadEmployeeDocument({
    required Uint8List bytes, required String fileName,
    required String documentType, String? userId,
  }) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final request = http.MultipartRequest('POST', _uri('/hr/documents'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['documentType'] = documentType;
    if (userId != null) request.fields['userId'] = userId;
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await _http.send(request);
    final response = await http.Response.fromStream(streamed);
    final decoded = response.body.isEmpty ? <String, dynamic>{} : _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(decoded['message']?.toString() ??
          'Employee document upload failed (${response.statusCode}).',
          statusCode: response.statusCode);
    }
    return decoded;
  }
  Future<Uint8List> downloadEmployeeDocument(int id) async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Your session has expired. Please sign in again.');
    }
    final response = await _http.get(_uri('/hr/documents/$id/download'),
        headers: {'Authorization': 'Bearer $token'});
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('Employee document download failed (${response.statusCode}).',
          statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }
  Future<Map<String, dynamic>> updateEmployeeDocumentExpiry(int id, DateTime? expiryDate) =>
      _request('PATCH', '/hr/documents/$id/expiry', authenticated: true,
          body: {'expiryDate': expiryDate == null
              ? null : expiryDate.toIso8601String().substring(0, 10)});

  Future<Map<String, dynamic>> reviewEmployeeDocument(
          int id, String status, String remarks) =>
      _request('PATCH', '/hr/documents/$id/review', authenticated: true,
          body: {'status': status, 'remarks': remarks});

  // ---- Ten ERP operations integrations ----------------------------------
  Future<List<Map<String, dynamic>>> _erpList(String endpoint,
      {Map<String, String>? query}) async {
    final result = await _request('GET', endpoint,
        authenticated: true, query: query);
    final items = result['items'];
    return items is List ? items.whereType<Map<String, dynamic>>().toList() : [];
  }

  Future<List<Map<String, dynamic>>> listTrainingCourses() =>
      _erpList('/erp/training/courses');
  Future<Map<String, dynamic>> createTrainingCourse(Map<String, dynamic> data) =>
      _request('POST', '/erp/training/courses', authenticated: true, body: data);
  Future<List<Map<String, dynamic>>> listTrainingAssignments({String? userId}) =>
      _erpList('/erp/training/assignments',
          query: userId == null ? null : {'userId': userId});
  Future<Map<String, dynamic>> assignTraining(Map<String, dynamic> data) =>
      _request('POST', '/erp/training/assignments', authenticated: true, body: data);
  Future<Map<String, dynamic>> updateTrainingStatus(int id, String status,
          {String? remarks}) =>
      _request('PATCH', '/erp/training/assignments/$id',
          authenticated: true, body: {'status': status, 'remarks': remarks});

  Future<List<Map<String, dynamic>>> listVendors() => _erpList('/erp/vendors');
  Future<Map<String, dynamic>> createVendor(Map<String, dynamic> data) =>
      _request('POST', '/erp/vendors', authenticated: true, body: data);
  Future<Map<String, dynamic>> updateVendorStatus(int id, String status) =>
      _request('PATCH', '/erp/vendors/$id/status',
          authenticated: true, body: {'status': status});

  Future<List<Map<String, dynamic>>> listContractors() => _erpList('/contractors');
  Future<Map<String, dynamic>> createContractor(Map<String, dynamic> data) =>
      _request('POST', '/contractors', authenticated: true, body: data);
  Future<Map<String, dynamic>> updateContractorStatus(int id, String status) =>
      _request('PATCH', '/contractors/$id/status',
          authenticated: true, body: {'status': status});
  Future<List<Map<String, dynamic>>> listProjectContractors(String projectId) =>
      _erpList('/projects/$projectId/contractors');
  Future<Map<String, dynamic>> assignContractorToProject(
          String projectId, Map<String, dynamic> data) =>
      _request('POST', '/projects/$projectId/contractors',
          authenticated: true, body: data);
  Future<Map<String, dynamic>> updateProjectContractorStatus(
          String projectId, int assignmentId, String status) =>
      _request('PATCH', '/projects/$projectId/contractors/$assignmentId/status',
          authenticated: true, body: {'status': status});

  Future<List<Map<String, dynamic>>> listPurchaseRequests({String? projectId}) =>
      _erpList('/erp/purchase-requests',
          query: projectId == null ? null : {'projectId': projectId});
  Future<Map<String, dynamic>> createPurchaseRequest(Map<String, dynamic> data) =>
      _request('POST', '/erp/purchase-requests', authenticated: true, body: data);
  Future<Map<String, dynamic>> reviewPurchaseRequest(int id, String status,
          {String? remarks}) =>
      _request('PATCH', '/erp/purchase-requests/$id/review',
          authenticated: true, body: {'status': status, 'remarks': remarks});
  Future<Map<String, dynamic>> updatePurchaseRequestStatus(int id, String status) =>
      _request('PATCH', '/erp/purchase-requests/$id/status',
          authenticated: true, body: {'status': status});

  Future<List<Map<String, dynamic>>> listMaterialConsumption(String projectId) =>
      _erpList('/erp/projects/$projectId/consumption');
  Future<Map<String, dynamic>> recordMaterialConsumption(
          String projectId, Map<String, dynamic> data) =>
      _request('POST', '/erp/projects/$projectId/consumption',
          authenticated: true, body: data);

  Future<List<Map<String, dynamic>>> listEquipment({String? projectId}) =>
      _erpList('/erp/equipment',
          query: projectId == null ? null : {'projectId': projectId});
  Future<Map<String, dynamic>> createEquipment(Map<String, dynamic> data) =>
      _request('POST', '/erp/equipment', authenticated: true, body: data);
  Future<List<Map<String, dynamic>>> listEquipmentMaintenance(int id) =>
      _erpList('/erp/equipment/$id/maintenance');
  Future<Map<String, dynamic>> addEquipmentMaintenance(
          int id, Map<String, dynamic> data) =>
      _request('POST', '/erp/equipment/$id/maintenance',
          authenticated: true, body: data);

  Future<List<Map<String, dynamic>>> listSiteInspections(String projectId) =>
      _erpList('/erp/projects/$projectId/inspections');
  Future<Map<String, dynamic>> scheduleSiteInspection(
          String projectId, Map<String, dynamic> data) =>
      _request('POST', '/erp/projects/$projectId/inspections',
          authenticated: true, body: data);
  Future<Map<String, dynamic>> updateSiteInspection(
          int id, Map<String, dynamic> data) =>
      _request('PATCH', '/erp/inspections/$id',
          authenticated: true, body: data);

  Future<List<Map<String, dynamic>>> listSupplierInvoices({String? projectId}) =>
      _erpList('/erp/invoices',
          query: projectId == null ? null : {'projectId': projectId});
  Future<Map<String, dynamic>> createSupplierInvoice(Map<String, dynamic> data) =>
      _request('POST', '/erp/invoices', authenticated: true, body: data);
  Future<List<Map<String, dynamic>>> listSupplierInvoicePayments(int id) =>
      _erpList('/erp/invoices/$id/payments');
  Future<Map<String, dynamic>> recordSupplierInvoicePayment(
          int id, num amount, {String? paymentDate, String? reference}) =>
      _request('PATCH', '/erp/invoices/$id/payment',
          authenticated: true, body: {
            'paymentAmount': amount,
            if (paymentDate != null) 'paymentDate': paymentDate,
            if (reference != null) 'reference': reference,
          });

  Future<Map<String, dynamic>> getCashFlowSummary(DateTime from, DateTime to) =>
      _request('GET', '/erp/cash-flow', authenticated: true, query: {
        'from': from.toIso8601String().substring(0, 10),
        'to': to.toIso8601String().substring(0, 10),
      });
  Future<Map<String, dynamic>> getProjectProfitability(String projectId) =>
      _request('GET', '/erp/projects/$projectId/profitability',
          authenticated: true);
  Future<Map<String, dynamic>> getErpAnalytics() =>
      _request('GET', '/erp/analytics', authenticated: true);

}
