import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api_client.dart';

class AppState extends ChangeNotifier {
  final ApiClient api = ApiClient();
  String? _pendingIdentifier;

  AppState() {
    _seedUsers();
    _seedInitialAuditLogs();
  }

  // ---- Session ------------------------------------------------------------
  bool loggedIn = false;
  AppUser? currentUser;
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier(ThemeMode.light);

  ThemeMode get themeMode => themeModeNotifier.value;

  Future<void> loadThemePreference() async {
    final preferences = await SharedPreferences.getInstance();
    themeModeNotifier.value = preferences.getBool('isDarkMode') == true
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> toggleThemeMode() async {
    themeModeNotifier.value =
        themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('isDarkMode', themeMode == ThemeMode.dark);
  }

  AppUser? _pendingOtpUser;
  bool get awaitingOtp => _pendingOtpUser != null;
  String? get pendingOtpEmail => _pendingOtpUser?.email;

  // ---- Data ---------------------------------------------------------------
  final List<AppUser> users = [];
  final Map<UserRole, List<AppNotification>> _roleNotifications = {};
  final List<AuditLog> _auditLogs = [];
  final List<ApprovalRequest> approvalRequests = [];
  final List<TaskItem> assignedTasks = [];
  int _auditSeq = 0;

  // ---- Seed Users ---------------------------------------------------------
  void _seedUsers() {
    users.addAll([
      AppUser(
        id: 'USR-001',
        employeeCode: 'EMP-ADMIN',
        fullName: 'System Administrator',
        email: 'admin@knrdreamhomes.com',
        mobile: '+91 90000 00001',
        department: 'IT / Systems',
        designation: 'System Admin',
        username: 'admin',
        role: UserRole.superAdmin,
        password: 'Admin@123',
      ),
      AppUser(
        id: 'USR-002',
        employeeCode: 'EMP-MD',
        fullName: 'Rahul R',
        email: 'md@knrdreamhomes.com',
        mobile: '+91 90000 00002',
        department: 'Management',
        designation: 'Managing Director',
        username: 'md',
        role: UserRole.managingDirector,
        password: 'Md@12345',
        assignedProjectIds: ['PRJ-001', 'PRJ-002'],
      ),
      AppUser(
        id: 'USR-003',
        employeeCode: 'EMP-PM01',
        fullName: 'S. Prakash',
        email: 'pm@knrdreamhomes.com',
        mobile: '+91 90000 00003',
        department: 'Project Management',
        designation: 'Project Manager',
        username: 'pm',
        role: UserRole.projectManager,
        password: 'Pm@12345',
        assignedProjectIds: ['PRJ-001', 'PRJ-002'],
      ),
      AppUser(
        id: 'USR-004',
        employeeCode: 'EMP-SE01',
        fullName: 'R. Karthik',
        email: 'site@knrdreamhomes.com',
        mobile: '+91 90000 00004',
        department: 'Project Execution',
        designation: 'Site Engineer',
        username: 'site',
        role: UserRole.siteEngineer,
        password: 'Site@123',
        assignedProjectIds: ['PRJ-001'],
      ),
      AppUser(
        id: 'USR-005',
        employeeCode: 'EMP-SP01',
        fullName: 'Store & Purchase Officer',
        email: 'stock@knrdreamhomes.com',
        mobile: '+91 90000 00005',
        department: 'Stores & Purchase',
        designation: 'Stock / Purchase Officer',
        username: 'stock',
        role: UserRole.storePurchaseOfficer,
        password: 'Stock@123',
      ),
      AppUser(
        id: 'USR-006',
        employeeCode: 'EMP-FN01',
        fullName: 'K. Arun',
        email: 'finance@knrdreamhomes.com',
        mobile: '+91 90000 00006',
        department: 'Finance',
        designation: 'Finance Officer',
        username: 'finance',
        role: UserRole.financeOfficer,
        password: 'Fin@12345',
      ),
      AppUser(
        id: 'USR-007',
        employeeCode: 'EMP-HR01',
        fullName: 'HR Admin',
        email: 'hr@knrdreamhomes.com',
        mobile: '+91 90000 00007',
        department: 'HR & Admin',
        designation: 'HR Admin',
        username: 'hr',
        role: UserRole.hrAdmin,
        password: 'Hr@12345',
      ),
      AppUser(
        id: 'USR-008',
        employeeCode: 'EMP-TR01',
        fullName: 'Trainee Engineer',
        email: 'trainee@knrdreamhomes.com',
        mobile: '+91 90000 00008',
        department: 'Project Execution',
        designation: 'Trainee',
        username: 'trainee',
        role: UserRole.trainee,
        password: 'Train@123',
      ),
      AppUser(
        id: 'USR-009',
        employeeCode: 'CL-001',
        fullName: 'Suresh Kumar',
        email: 'suresh@client.com',
        mobile: '+91 98400 11111',
        department: 'Client',
        designation: 'Client',
        username: 'client',
        role: UserRole.client,
        password: 'Client@123',
        assignedProjectIds: ['PRJ-001'],
      ),
    ]);
  }

  void _seedInitialAuditLogs() {
    _auditLogs.addAll([
      AuditLog(
        id: 'AUD-0001',
        userId: 'USR-002',
        actorName: 'Rahul R',
        action: AuditAction.login,
        detail: 'Initial demo session logged in',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      AuditLog(
        id: 'AUD-0002',
        userId: 'USR-004',
        actorName: 'R. Karthik',
        action: AuditAction.login,
        detail: 'Site Engineer logged in',
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      AuditLog(
        id: 'AUD-0003',
        userId: 'USR-008',
        actorName: 'Trainee Engineer',
        action: AuditAction.login,
        detail: 'Trainee logged in',
        timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    ]);
    _auditSeq = 3;
  }

  // ---- Remote approvals ---------------------------------------------------
  bool approvalsLoading = false;
  String? approvalsError;

  int get pendingMdApprovalsCount => approvalRequests
      .where((r) => r.status == ApprovalRequestStatus.pending)
      .length;

  ApprovalRequest _approvalFromApi(Map<String, dynamic> data) {
    final rawStatus = (data['status'] ?? 'PENDING').toString().toUpperCase();
    final status = switch (rawStatus) {
      'PROCEEDED' || 'APPROVED' => ApprovalRequestStatus.approved,
      'TERMINATED' || 'REJECTED' => ApprovalRequestStatus.terminated,
      'NEED REVIEW' || 'NEED_REVIEW' => ApprovalRequestStatus.needReview,
      _ => ApprovalRequestStatus.pending,
    };
    final rawAttachments = data['attachments'];
    return ApprovalRequest(
      id: data['id']?.toString() ?? '',
      senderId: data['senderId']?.toString() ?? '',
      senderName: data['senderName']?.toString() ?? 'Unknown requester',
      senderRole: data['senderRole']?.toString() ?? '',
      title: data['title']?.toString() ?? 'Approval request',
      message: data['message']?.toString() ?? '',
      timestamp: DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      attachments: rawAttachments is List
          ? rawAttachments.map((item) => item.toString()).toList()
          : const [],
      status: status,
      responseReason: data['responseReason']?.toString() ?? '',
    );
  }

  Future<void> refreshApprovalsRemote() async {
    approvalsLoading = true;
    approvalsError = null;
    notifyListeners();
    try {
      final rows = await api.listApprovals();
      approvalRequests
        ..clear()
        ..addAll(rows.map(_approvalFromApi));
    } on ApiException catch (e) {
      approvalsError = e.message;
    } catch (_) {
      approvalsError =
          'Unable to load approvals. Check the backend connection.';
    } finally {
      approvalsLoading = false;
      notifyListeners();
    }
  }

  Future<String?> respondToApprovalRemote(
    ApprovalRequest req, {
    required String status,
    String reason = '',
  }) async {
    try {
      await api.respondToApproval(req.id, status, reason);
      await refreshApprovalsRemote();
      logAudit(
        status == 'TERMINATED' ? AuditAction.rejection : AuditAction.approval,
        'Approval ${req.id} updated to $status',
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update approval. Check the backend connection.';
    }
  }

  // ---- Finance transactions (remote) -------------------------------------
  final List<Map<String, dynamic>> remoteFinanceTransactions = [];
  bool financeTransactionsLoading = false;
  String? financeTransactionsError;

  Future<void> refreshFinanceTransactionsRemote({String? projectId}) async {
    financeTransactionsLoading = true;
    financeTransactionsError = null;
    notifyListeners();
    try {
      final rows = await api.listFinanceTransactions(projectId: projectId);
      remoteFinanceTransactions
        ..clear()
        ..addAll(rows);
    } on ApiException catch (e) {
      financeTransactionsError = e.message;
    } catch (_) {
      financeTransactionsError =
          'Unable to load finance transactions. Check the backend connection.';
    } finally {
      financeTransactionsLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createFinanceTransactionRemote({
    String? projectId,
    required String title,
    required String note,
    required int amount,
    required bool income,
    required DateTime txnDate,
  }) async {
    if (title.trim().isEmpty) return 'Transaction title is required.';
    if (amount <= 0) return 'Enter an amount greater than zero.';
    try {
      await api.createFinanceTransaction({
        if (projectId != null && projectId.trim().isNotEmpty)
          'projectId': projectId,
        'title': title.trim(),
        'note': note.trim(),
        'amount': amount,
        'income': income,
        'txnDate': txnDate.toIso8601String().split('T').first,
        'status': 'approved',
      });
      await refreshFinanceTransactionsRemote();
      logAudit(
        AuditAction.approval,
        'Recorded ${income ? 'income' : 'expense'} transaction: ${title.trim()}',
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save transaction. Check the backend connection.';
    }
  }

  int get financeIncomeTotal =>
      remoteFinanceTransactions.where((row) => row['income'] == true).fold<int>(
          0,
          (sum, row) =>
              sum + (int.tryParse(row['amount']?.toString() ?? '') ?? 0));

  int get financeExpenseTotal =>
      remoteFinanceTransactions.where((row) => row['income'] != true).fold<int>(
          0,
          (sum, row) =>
              sum + (int.tryParse(row['amount']?.toString() ?? '') ?? 0));

  // ---- Project finance: cost items, variations and closure ---------------
  final Map<String, List<Map<String, dynamic>>> remoteProjectCostItems = {};
  final Map<String, Map<String, dynamic>> remoteProjectBudgetForecast = {};
  final Map<String, List<Map<String, dynamic>>> remoteProjectVariations = {};
  final Map<String, Map<String, dynamic>> remoteProjectClosures = {};
  final Set<String> projectFinanceLoading = {};
  final Map<String, String> projectFinanceErrors = {};

  Future<void> refreshProjectFinanceRemote(String projectId) async {
    projectFinanceLoading.add(projectId);
    projectFinanceErrors.remove(projectId);
    notifyListeners();
    try {
      // These endpoints return different collection types. Fetch them into
      // explicitly typed variables instead of relying on Future.wait's
      // common Object result type.
      final costItems = await api.listProjectCostItems(projectId);
      final variations = await api.listProjectVariations(projectId);
      final budgetForecast = await api.getProjectBudgetForecast(projectId);
      remoteProjectCostItems[projectId] = costItems;
      remoteProjectVariations[projectId] = variations;
      remoteProjectBudgetForecast[projectId] = budgetForecast;
      try {
        remoteProjectClosures[projectId] =
            await api.getProjectFinancialClosure(projectId);
      } on ApiException catch (e) {
        // A project may not have a closure record until Finance creates one.
        if (e.statusCode == 404) {
          remoteProjectClosures[projectId] = {
            'projectId': projectId,
            'originalContractValue': 0,
            'revisedContractValue': 0,
            'customerReceipts': 0,
            'supplierDues': 0,
            'subcontractorDues': 0,
          };
        } else {
          rethrow;
        }
      }
    } on ApiException catch (e) {
      projectFinanceErrors[projectId] = e.message;
    } catch (_) {
      projectFinanceErrors[projectId] =
          'Unable to load project finance details. Check the backend connection.';
    } finally {
      projectFinanceLoading.remove(projectId);
      notifyListeners();
    }
  }

  Future<String?> saveProjectCostItemRemote({
    required String projectId,
    required String category,
    required int estimatedCost,
    required int actualCost,
    required String remarks,
  }) async {
    if (category.trim().isEmpty) return 'Cost category is required.';
    if (estimatedCost < 0 || actualCost < 0) {
      return 'Costs cannot be negative.';
    }
    try {
      await api.saveProjectCostItem(projectId, {
        'category': category.trim(),
        'estimatedCost': estimatedCost,
        'actualCost': actualCost,
        'remarks': remarks.trim(),
      });
      await refreshProjectFinanceRemote(projectId);
      logAudit(AuditAction.approval,
          'Saved project cost item for $projectId: ${category.trim()}');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the project cost item.';
    }
  }

  Future<String?> updateProjectCostItemRemote({
    required String projectId,
    required int itemId,
    required String category,
    required int estimatedCost,
    required int actualCost,
    required String remarks,
  }) async {
    if (category.trim().isEmpty) return 'Cost category is required.';
    if (estimatedCost < 0 || actualCost < 0) return 'Costs cannot be negative.';
    try {
      await api.updateProjectCostItem(projectId, itemId, {
        'category': category.trim(), 'estimatedCost': estimatedCost,
        'actualCost': actualCost, 'remarks': remarks.trim(),
      });
      await refreshProjectFinanceRemote(projectId);
      logAudit(AuditAction.approval, 'Updated project cost item $itemId for $projectId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update the project cost item.';
    }
  }

  Future<String?> saveProjectVariationRemote({
    required String projectId,
    required String description,
    required int amount,
    required DateTime variationDate,
  }) async {
    if (description.trim().isEmpty) return 'Variation description is required.';
    if (amount <= 0) return 'Variation amount must be greater than zero.';
    try {
      await api.saveProjectVariation(projectId, {
        'description': description.trim(),
        'amount': amount,
        'variationDate': variationDate.toIso8601String().split('T').first,
        'approved': false,
      });
      await refreshProjectFinanceRemote(projectId);
      logAudit(
          AuditAction.approval, 'Submitted project variation for $projectId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the project variation.';
    }
  }

  Future<String?> saveProjectClosureRemote({
    required String projectId,
    required int originalContractValue,
    required int revisedContractValue,
    required int customerReceipts,
    required int supplierDues,
    required int subcontractorDues,
  }) async {
    final values = [
      originalContractValue,
      revisedContractValue,
      customerReceipts,
      supplierDues,
      subcontractorDues,
    ];
    if (values.any((value) => value < 0)) {
      return 'Financial values cannot be negative.';
    }
    try {
      final saved = await api.saveProjectFinancialClosure(projectId, {
        'originalContractValue': originalContractValue,
        'revisedContractValue': revisedContractValue,
        'customerReceipts': customerReceipts,
        'supplierDues': supplierDues,
        'subcontractorDues': subcontractorDues,
      });
      remoteProjectClosures[projectId] = saved;
      logAudit(
          AuditAction.approval, 'Updated financial closure for $projectId');
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the financial closure.';
    }
  }

  // ---- Materials, GRNs and project issues (remote) -----------------------
  final Map<String, List<Map<String, dynamic>>> remoteMaterialPlans = {};
  final Map<String, List<Map<String, dynamic>>> remoteGoodsReceipts = {};
  final Map<String, List<Map<String, dynamic>>> remoteMaterialIssues = {};
  final Set<String> materialsLoading = {};
  final Map<String, String> materialsErrors = {};

  Future<void> refreshMaterialsRemote(String projectId) async {
    materialsLoading.add(projectId);
    materialsErrors.remove(projectId);
    notifyListeners();
    try {
      final results = await Future.wait([
        api.listMaterialPlans(projectId),
        api.listGoodsReceipts(projectId),
        api.listMaterialIssues(projectId),
      ]);
      remoteMaterialPlans[projectId] = results[0];
      remoteGoodsReceipts[projectId] = results[1];
      remoteMaterialIssues[projectId] = results[2];
    } on ApiException catch (e) {
      materialsErrors[projectId] = e.message;
    } catch (_) {
      materialsErrors[projectId] =
          'Unable to load material records. Check the backend connection.';
    } finally {
      materialsLoading.remove(projectId);
      notifyListeners();
    }
  }

  Future<String?> saveMaterialPlanRemote({
    required String projectId,
    required String material,
    required String unit,
    required double plannedQty,
    required double issuedQty,
    required double actualQty,
    required double wastageQty,
    required double returnQty,
    required double estimatedRate,
    required double actualRate,
  }) async {
    if (material.trim().isEmpty || unit.trim().isEmpty) {
      return 'Material name and unit are required.';
    }
    if ([
      plannedQty,
      issuedQty,
      actualQty,
      wastageQty,
      returnQty,
      estimatedRate,
      actualRate
    ].any((value) => value < 0)) {
      return 'Material quantities and rates cannot be negative.';
    }
    try {
      await api.saveMaterialPlan(projectId, {
        'material': material.trim(),
        'unit': unit.trim(),
        'plannedQty': plannedQty,
        'issuedQty': issuedQty,
        'actualQty': actualQty,
        'wastageQty': wastageQty,
        'returnQty': returnQty,
        'estimatedRate': estimatedRate,
        'actualRate': actualRate,
      });
      await refreshMaterialsRemote(projectId);
      logAudit(AuditAction.workAssigned,
          'Saved material plan for $projectId: ${material.trim()}');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the material plan.';
    }
  }

  Future<String?> saveGoodsReceiptRemote({
    required String projectId,
    required String vendor,
    required String material,
    required double receivedQty,
    required String unit,
    required DateTime receivedDate,
    required String poId,
    required String challanNo,
    required String remarks,
  }) async {
    if (vendor.trim().isEmpty ||
        material.trim().isEmpty ||
        unit.trim().isEmpty) {
      return 'Vendor, material and unit are required.';
    }
    if (receivedQty <= 0) return 'Received quantity must be greater than zero.';
    try {
      await api.saveGoodsReceipt(projectId, {
        'vendor': vendor.trim(),
        'material': material.trim(),
        'receivedQty': receivedQty,
        'unit': unit.trim(),
        'receivedDate': receivedDate.toIso8601String().split('T').first,
        if (poId.trim().isNotEmpty) 'poId': poId.trim(),
        if (challanNo.trim().isNotEmpty) 'challanNo': challanNo.trim(),
        if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
      });
      await refreshMaterialsRemote(projectId);
      logAudit(AuditAction.workAssigned,
          'Recorded goods receipt for $projectId: ${material.trim()}');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the goods receipt.';
    }
  }

  Future<String?> saveMaterialIssueRemote({
    required String projectId,
    required String material,
    required double quantity,
    required String unit,
    required String issuedTo,
    required DateTime issueDate,
    int? stageNumber,
    required String remarks,
  }) async {
    if (material.trim().isEmpty ||
        unit.trim().isEmpty ||
        issuedTo.trim().isEmpty) {
      return 'Material, unit and issued-to fields are required.';
    }
    if (quantity <= 0) return 'Issue quantity must be greater than zero.';
    try {
      await api.saveMaterialIssue(projectId, {
        'material': material.trim(),
        'quantity': quantity,
        'unit': unit.trim(),
        'issuedTo': issuedTo.trim(),
        'issueDate': issueDate.toIso8601String().split('T').first,
        if (stageNumber != null) 'stageNumber': stageNumber,
        if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
      });
      await refreshMaterialsRemote(projectId);
      logAudit(AuditAction.workAssigned,
          'Recorded material issue for $projectId: ${material.trim()}');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the material issue.';
    }
  }

  // ---- Labour management (remote) ----------------------------------------
  final Map<String, List<Map<String, dynamic>>> remoteLabourRecords = {};
  final Set<String> labourLoading = {};
  final Map<String, String> labourErrors = {};

  Future<void> refreshLabourRemote(String projectId) async {
    labourLoading.add(projectId);
    labourErrors.remove(projectId);
    notifyListeners();
    try {
      remoteLabourRecords[projectId] = await api.listLabourRecords(projectId);
    } on ApiException catch (e) {
      labourErrors[projectId] = e.message;
    } catch (_) {
      labourErrors[projectId] =
          'Unable to load labour records. Check the backend connection.';
    } finally {
      labourLoading.remove(projectId);
      notifyListeners();
    }
  }

  Future<String?> saveLabourRecordRemote({
    required String projectId,
    required String trade,
    required int workerCount,
    required String contractor,
    required DateTime workDate,
    required double hours,
    int? stageNumber,
  }) async {
    if (trade.trim().isEmpty) return 'Labour trade is required.';
    if (workerCount <= 0) return 'Worker count must be greater than zero.';
    if (hours <= 0 || hours > 24) {
      return 'Working hours must be between 0 and 24.';
    }
    if (stageNumber != null && stageNumber < 1) {
      return 'Stage number must be a positive integer.';
    }
    try {
      await api.saveLabourRecord(projectId, {
        'trade': trade.trim(),
        'workerCount': workerCount,
        if (contractor.trim().isNotEmpty) 'contractor': contractor.trim(),
        'workDate': workDate.toIso8601String().split('T').first,
        'hours': hours,
        if (stageNumber != null) 'stageNumber': stageNumber,
      });
      await refreshLabourRemote(projectId);
      logAudit(AuditAction.workAssigned,
          'Recorded labour workers for project $projectId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the labour record.';
    }
  }

  // ---- Quality, safety and project handover ------------------------------
  static const List<String> qualityKinds = [
    'cube-tests',
    'certificates',
    'leak-tests',
    'incidents',
    'snags',
  ];
  final Map<String, Map<String, List<Map<String, dynamic>>>>
      remoteQualityRecords = {};
  final Map<String, Map<String, dynamic>> remoteHandoverChecklists = {};
  final Set<String> qualityLoading = {};
  final Map<String, String> qualityErrors = {};

  Future<void> refreshQualityRemote(String projectId) async {
    qualityLoading.add(projectId);
    qualityErrors.remove(projectId);
    notifyListeners();
    try {
      final responses = await Future.wait([
        for (final kind in qualityKinds)
          api.listQualityRecords(projectId, kind),
        api.getHandoverChecklist(projectId),
      ]);
      final records = <String, List<Map<String, dynamic>>>{};
      for (var i = 0; i < qualityKinds.length; i++) {
        records[qualityKinds[i]] = responses[i] as List<Map<String, dynamic>>;
      }
      remoteQualityRecords[projectId] = records;
      remoteHandoverChecklists[projectId] =
          responses[qualityKinds.length] as Map<String, dynamic>;
    } on ApiException catch (e) {
      qualityErrors[projectId] = e.message;
    } catch (_) {
      qualityErrors[projectId] =
          'Unable to load quality records. Check the backend connection.';
    } finally {
      qualityLoading.remove(projectId);
      notifyListeners();
    }
  }

  Future<String?> saveQualityRecordRemote({
    required String projectId,
    required String kind,
    required Map<String, dynamic> data,
  }) async {
    if (!qualityKinds.contains(kind)) return 'Unsupported quality record type.';
    try {
      await api.saveQualityRecord(projectId, kind, data);
      await refreshQualityRemote(projectId);
      logAudit(AuditAction.workAssigned,
          'Saved $kind record for project $projectId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the quality record.';
    }
  }

  Future<String?> saveHandoverRemote(
    String projectId,
    Map<String, dynamic> checklist,
  ) async {
    try {
      final saved = await api.saveHandoverChecklist(projectId, checklist);
      remoteHandoverChecklists[projectId] = saved;
      logAudit(AuditAction.approval,
          'Updated project handover checklist for $projectId');
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save the handover checklist.';
    }
  }

  // ---- Remote notifications ----------------------------------------------
  bool notificationsLoading = false;
  String? notificationsError;

  NotificationKind _notificationKind(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'stock':
        return NotificationKind.stock;
      case 'approval':
        return NotificationKind.approval;
      case 'lead':
        return NotificationKind.lead;
      case 'milestone':
        return NotificationKind.milestone;
      default:
        return NotificationKind.task;
    }
  }

  NotificationPriority _notificationPriority(String? value) =>
      (value ?? '').toLowerCase() == 'high'
          ? NotificationPriority.high
          : NotificationPriority.normal;

  AppNotification _notificationFromApi(Map<String, dynamic> data) {
    final createdAt = DateTime.tryParse(data['createdAt']?.toString() ?? '');
    return AppNotification(
      id: int.tryParse(data['id']?.toString() ?? ''),
      title: data['title']?.toString() ?? 'Notification',
      body: data['body']?.toString() ?? '',
      timeLabel: data['timeLabel']?.toString() ??
          (createdAt == null ? '' : createdAt.toLocal().toString()),
      kind: _notificationKind(data['kind']?.toString()),
      priority: _notificationPriority(data['priority']?.toString()),
      read: data['read'] == true,
      createdAt: createdAt,
    );
  }

  Future<void> refreshNotificationsRemote() async {
    if (currentUser == null) return;
    notificationsLoading = true;
    notificationsError = null;
    notifyListeners();
    try {
      final rows = await api.listNotifications();
      _roleNotifications[currentUser!.role] =
          rows.map(_notificationFromApi).toList();
    } on ApiException catch (e) {
      notificationsError = e.message;
    } catch (_) {
      notificationsError =
          'Unable to load notifications. Check the backend connection.';
    } finally {
      notificationsLoading = false;
      notifyListeners();
    }
  }

  List<AppNotification> notificationsFor(UserRole role) =>
      _roleNotifications[role] ?? const [];

  List<AppNotification> notificationsByPriority(
      UserRole role, NotificationPriority priority) {
    return notificationsFor(role).where((n) => n.priority == priority).toList();
  }

  int unreadCountForPriority(UserRole role, NotificationPriority priority) {
    return notificationsFor(role)
        .where((n) => n.priority == priority && !n.read)
        .length;
  }

  Future<String?> markReadRemote(AppNotification notification) async {
    if (notification.read) return null;
    final id = notification.id;
    if (id == null) {
      return 'This notification has no server ID. Refresh and try again.';
    }
    try {
      await api.markNotificationRead(id);
      notification.read = true;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to mark notification as read.';
    }
  }

  Future<void> markCategoryRead(
      UserRole role, NotificationPriority priority) async {
    final unread = notificationsFor(role)
        .where((n) => n.priority == priority && !n.read)
        .toList();
    for (final notification in unread) {
      final error = await markReadRemote(notification);
      if (error != null) {
        notificationsError = error;
        break;
      }
    }
    notifyListeners();
  }

  // ---- Assigned Tasks Unread Tracking (per role) --------------------------
  final Map<UserRole, int> _unreadTasks = {
    UserRole.trainee: 3,
    UserRole.storePurchaseOfficer: 2,
    UserRole.hrAdmin: 2,
    UserRole.financeOfficer: 2,
    UserRole.siteEngineer: 3,
  };

  int unreadTasksFor(UserRole role) => _unreadTasks[role] ?? 0;

  void markTasksRead(UserRole role) {
    _unreadTasks[role] = 0;
    notifyListeners();
  }

  // ---- Audit Trail API ----------------------------------------------------
  void logAudit(AuditAction action, String detail) {
    final u = currentUser;
    if (u == null) return;
    _auditLogs.insert(
      0,
      AuditLog(
        id: 'AUD-${(++_auditSeq).toString().padLeft(4, '0')}',
        userId: u.id,
        actorName: u.fullName,
        action: action,
        detail: detail,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  List<AuditLog> get myAuditLogs {
    final u = currentUser;
    if (u == null) return const [];
    return _auditLogs.where((l) => l.userId == u.id).toList();
  }

  List<AuditLog> get allAuditLogs => List.unmodifiable(_auditLogs);

  void deleteAuditLog(String auditId) {
    _auditLogs.removeWhere((l) => l.id == auditId);
    logAudit(AuditAction.auditDeleted, 'Deleted audit log $auditId');
  }

  // ---- Profile Update API -------------------------------------------------
  Future<String?> updateProfileRemote({
    required String fullName,
    required String contactNumber,
    String? dateOfBirth,
    String? homeAddress,
    String? emergencyContactNumber,
    String? emergencyContactAddress,
    String? socialMediaLinks,
  }) async {
    final user = currentUser;
    if (user == null) return 'Please sign in again.';
    if (fullName.trim().isEmpty) return 'Full name is required.';
    try {
      final updated = await api.updateOwnProfile(user.id, {
        'fullName': fullName.trim(),
        'mobile': contactNumber.trim(),
        'dateOfBirth': dateOfBirth,
        'homeAddress': homeAddress?.trim() ?? '',
        'emergencyContactNumber': emergencyContactNumber?.trim() ?? '',
        'emergencyContactAddress': emergencyContactAddress?.trim() ?? '',
        'socialMediaLinks': socialMediaLinks?.trim() ?? '',
      });
      currentUser = _userFromApi(updated);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save profile. Check the backend connection.';
    }
  }

  Future<String?> changeOwnPasswordRemote({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = currentUser;
    if (user == null) return 'Please sign in again.';
    try {
      await api.changeOwnPassword(
        id: user.id,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to change password. Check the backend connection.';
    }
  }

  // ---- Creation Hierarchy -------------------------------------------------
  List<UserRole> creatableRolesFor(UserRole creator) {
    switch (creator) {
      case UserRole.managingDirector:
        return const [
          UserRole.hrAdmin,
          UserRole.siteEngineer,
          UserRole.financeOfficer,
          UserRole.storePurchaseOfficer,
          UserRole.projectManager,
          UserRole.trainee,
        ];
      case UserRole.projectManager:
        return const [
          UserRole.client,
          UserRole.trainee,
        ];
      default:
        return const [];
    }
  }

  List<UserRole> get currentCreatableRoles {
    final u = currentUser;
    if (u == null) return const [];
    return creatableRolesFor(u.role);
  }

  AppUser? createUserSimple({
    required String fullName,
    required String username,
    required String password,
    required String email,
    required UserRole designation,
  }) {
    final u = currentUser;
    if (u == null) return null;
    if (!creatableRolesFor(u.role).contains(designation)) return null;
    if (users.any((x) =>
        x.username.toLowerCase() == username.toLowerCase() ||
        x.email.toLowerCase() == email.toLowerCase())) {
      return null;
    }

    final nextNum = (users.length + 1).toString().padLeft(3, '0');
    final isClient = designation == UserRole.client;
    final newUser = AppUser(
      id: 'USR-$nextNum',
      employeeCode: '${isClient ? 'CL' : 'EMP'}-$nextNum',
      fullName: fullName,
      email: email,
      mobile: '+91 90000 00$nextNum',
      department: designation.label,
      designation: designation.label,
      username: username,
      role: designation,
      password: password,
      mfaEnabled: true,
      otpVerifiedAt: null,
      createdBy: u.id,
      approvedBy: u.id,
      createdAt: DateTime.now(),
      assignedProjectIds: const [],
    );
    users.add(newUser);

    logAudit(
      AuditAction.userCreated,
      '${u.role.label} created $username (${designation.label}); welcome email queued to $email',
    );
    notifyListeners();
    return newUser;
  }

  bool usersLoading = false;
  String? usersError;

  Future<void> refreshUsersRemote() async {
    usersLoading = true;
    usersError = null;
    notifyListeners();
    try {
      final remoteUsers = await api.listUsers();
      users
        ..clear()
        ..addAll(remoteUsers.map(_userFromApi));
    } on ApiException catch (e) {
      usersError = e.message;
    } catch (_) {
      usersError = 'Unable to load employees. Check the backend connection.';
    } finally {
      usersLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createUserRemote({
    required String fullName,
    required String username,
    required String password,
    required String email,
    required UserRole designation,
  }) async {
    final actor = currentUser;
    if (actor == null || !creatableRolesFor(actor.role).contains(designation)) {
      return 'You are not permitted to create this role.';
    }
    try {
      await api.createUser(
        fullName: fullName,
        username: username,
        password: password,
        email: email,
        designation: designation.label,
        role: designation.name,
        department: designation.label,
      );
      await refreshUsersRemote();
      logAudit(
          AuditAction.userCreated, 'Created $username (${designation.label})');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to create user. Check the backend connection.';
    }
  }

  Future<String?> updateUserRemote({
    required String userId,
    required String fullName,
    required String mobile,
    required String department,
    required String designation,
  }) async {
    try {
      await api.updateUser(userId, {
        'fullName': fullName,
        'mobile': mobile,
        'department': department,
        'designation': designation,
      });
      await refreshUsersRemote();
      logAudit(AuditAction.userUpdated, 'Updated user $userId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update user. Check the backend connection.';
    }
  }

  Future<String?> updateUserRoleRemote({
    required String userId,
    required UserRole role,
  }) async {
    final actor = currentUser;
    AppUser? target;
    for (final user in users) {
      if (user.id == userId) {
        target = user;
        break;
      }
    }
    if (actor == null || target == null) {
      return 'User or current session was not found.';
    }
    if (actor.id == userId) return 'You cannot change your own role.';
    if (target.role.hierarchyLevel >= actor.role.hierarchyLevel ||
        role.hierarchyLevel >= actor.role.hierarchyLevel ||
        role == UserRole.superAdmin) {
      return 'You can only assign roles below your own access level.';
    }
    try {
      await api.updateUserRole(userId, _roleToApi(role));
      await refreshUsersRemote();
      logAudit(
          AuditAction.userUpdated, 'Changed role for $userId to ${role.name}');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update role. Check the backend connection.';
    }
  }

  Future<Map<String, dynamic>?> getUserPermissionsRemote(String userId) async {
    try {
      return await api.getUserPermissions(userId);
    } on ApiException {
      return null;
    } catch (_) {
      return null;
    }
  }

  String _roleToApi(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return 'superAdmin';
      case UserRole.managingDirector:
        return 'managingDirector';
      case UserRole.projectManager:
        return 'projectManager';
      case UserRole.financeOfficer:
        return 'financeOfficer';
      case UserRole.hrAdmin:
        return 'hrAdmin';
      case UserRole.siteEngineer:
        return 'siteEngineer';
      case UserRole.storePurchaseOfficer:
        return 'storePurchaseOfficer';
      case UserRole.trainee:
        return 'trainee';
      case UserRole.employee:
        return 'employee';
      case UserRole.client:
        return 'client';
    }
  }

  Future<String?> setUserActiveRemote(String userId, bool active) async {
    try {
      await api.setUserActive(userId, active);
      await refreshUsersRemote();
      logAudit(AuditAction.userUpdated,
          '${active ? 'Activated' : 'Deactivated'} user $userId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to change user status. Check the backend connection.';
    }
  }

  // ---- Remote task management -------------------------------------------
  final List<Map<String, dynamic>> remoteTasks = [];
  bool tasksLoading = false;
  String? tasksError;

  Future<void> refreshTasksRemote() async {
    tasksLoading = true;
    tasksError = null;
    notifyListeners();
    try {
      final rows = await api.listTasks();
      remoteTasks
        ..clear()
        ..addAll(rows);
    } on ApiException catch (e) {
      tasksError = e.message;
    } catch (_) {
      tasksError = 'Unable to load tasks. Check the backend connection.';
    } finally {
      tasksLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createTaskRemote({
    required String title,
    required String description,
    required String projectId,
    required String assignedTo,
    DateTime? dueDate,
  }) async {
    try {
      final due = dueDate ?? DateTime.now().add(const Duration(days: 2));
      await api.createTask({
        'title': title.trim(),
        'project': description.trim(),
        'projectId': projectId.trim(),
        'assignedTo': assignedTo,
        'dueDate': due.toIso8601String().split('T').first,
        'done': false,
      });
      await refreshTasksRemote();
      logAudit(AuditAction.workAssigned,
          'Assigned task "${title.trim()}" to $assignedTo');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to assign task. Check the backend connection.';
    }
  }

  Future<String?> updateTaskRemote({
    required int taskId,
    required String assignedTo,
    required DateTime dueDate,
  }) async {
    try {
      await api.updateTask(taskId, {
        'assignedTo': assignedTo.trim(),
        'dueDate': dueDate.toIso8601String().split('T').first,
      });
      await refreshTasksRemote();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update task assignment. Check the backend connection.';
    }
  }

  Future<String?> setTaskDoneRemote(int taskId, bool done) async {
    try {
      await api.setTaskDone(taskId, done);
      await refreshTasksRemote();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to update task status. Check the backend connection.';
    }
  }

  final List<Map<String, dynamic>> remoteProjects = [];
  bool projectsLoading = false;
  String? projectsError;

  Future<void> refreshProjectsRemote() async {
    projectsLoading = true;
    projectsError = null;
    notifyListeners();
    try {
      final rows = await api.listProjects();
      remoteProjects
        ..clear()
        ..addAll(rows);
    } on ApiException catch (e) {
      projectsError = e.message;
    } catch (_) {
      projectsError = 'Unable to load projects. Check the backend connection.';
    } finally {
      projectsLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createProjectRemote(
      {required String name, required String client}) async {
    try {
      await api.createProject(
          {'name': name.trim(), 'client': client.trim(), 'status': 'PLANNING'});
      await refreshProjectsRemote();
      logAudit(AuditAction.projectAllocated, 'Created project $name');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to create project. Check the backend connection.';
    }
  }

  // ---- Project stage progress (remote) ------------------------------------
  final Map<String, List<Map<String, dynamic>>> remoteProjectStages = {};
  final Map<String, bool> projectStagesLoading = {};
  final Map<String, String?> projectStagesErrors = {};

  Future<void> refreshProjectStagesRemote(String projectId) async {
    projectStagesLoading[projectId] = true;
    projectStagesErrors[projectId] = null;
    notifyListeners();
    try {
      final rows = await api.listProjectStages(projectId);
      remoteProjectStages[projectId] = rows;
    } on ApiException catch (e) {
      projectStagesErrors[projectId] = e.message;
    } catch (_) {
      projectStagesErrors[projectId] =
          'Unable to load project stages. Check the backend connection.';
    } finally {
      projectStagesLoading[projectId] = false;
      notifyListeners();
    }
  }

  Future<String?> updateProjectStageRemote({
    required String projectId,
    required int stageNumber,
    required int progress,
    required int actualCost,
    String? remarks,
    String? inspectionStatus,
    String? approvalStatus,
  }) async {
    try {
      await api.updateProjectStage(projectId, stageNumber, {
        'progress': progress.clamp(0, 100),
        'actualCost': actualCost,
        if (remarks != null) 'remarks': remarks.trim(),
        if (inspectionStatus != null) 'inspectionStatus': inspectionStatus,
        if (approvalStatus != null) 'approvalStatus': approvalStatus,
      });
      await refreshProjectStagesRemote(projectId);
      logAudit(
        AuditAction.workAssigned,
        'Updated stage $stageNumber progress to ${progress.clamp(0, 100)}% for $projectId',
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to save stage progress. Check the backend connection.';
    }
  }

  // ---- Project Allocation & Updates (Project Manager) ---------------------
  AppUser? findUserByIdOrCode(String idOrCode) {
    final q = idOrCode.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final u in users) {
      if (u.id.toLowerCase() == q ||
          u.employeeCode.toLowerCase() == q ||
          u.username.toLowerCase() == q ||
          u.email.toLowerCase() == q ||
          u.mobile.toLowerCase() == q) {
        return u;
      }
    }
    return null;
  }

  Future<String?> allocateProjectToUserRemote({
    required String userIdOrCode,
    required String projectId,
  }) async {
    final user = findUserByIdOrCode(userIdOrCode);
    if (user == null) {
      return 'Employee or client was not found. Refresh users and check the ID.';
    }
    final pid = projectId.trim();
    if (pid.isEmpty) return 'Please enter a project ID.';
    Map<String, dynamic>? matchedProject;
    for (final project in remoteProjects) {
      if (project['id']?.toString().toLowerCase() == pid.toLowerCase()) {
        matchedProject = project;
        break;
      }
    }
    if (matchedProject == null) {
      return 'Project was not found. Refresh projects and check the project ID.';
    }
    final canonicalProjectId = matchedProject['id'].toString();
    try {
      final existingAssignments =
          await api.listProjectAssignments(canonicalProjectId);
      if (existingAssignments.any(
        (assignment) => assignment['userId']?.toString() == user.id,
      )) {
        return 'This user is already assigned to project $canonicalProjectId.';
      }
      await api.assignProjectUser(canonicalProjectId, user.id);
      await refreshUsersRemote();
      logAudit(
        AuditAction.projectAllocated,
        'Allocated project $canonicalProjectId to ${user.fullName} (${user.employeeCode})',
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to allocate project. Check the backend connection.';
    }
  }

  String? projectAssignmentsError;

  Future<List<Map<String, dynamic>>> loadProjectAssignmentsRemote(
      String projectId) async {
    projectAssignmentsError = null;
    try {
      return await api.listProjectAssignments(projectId);
    } on ApiException catch (e) {
      projectAssignmentsError = e.message;
      return [];
    } catch (_) {
      projectAssignmentsError = 'Unable to load project assignments.';
      return [];
    }
  }

  Future<String?> removeProjectAssignmentRemote({
    required String projectId,
    required String userId,
  }) async {
    try {
      await api.removeProjectUser(projectId, userId);
      await refreshUsersRemote();
      logAudit(AuditAction.projectAllocated,
          'Removed user $userId from project $projectId');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to remove the project assignment. Check the backend connection.';
    }
  }

  bool allocateProjectToUser({
    required String userIdOrCode,
    required String projectId,
  }) {
    final user = findUserByIdOrCode(userIdOrCode);
    if (user == null) return false;

    final pid = projectId.trim().toUpperCase();
    if (pid.isEmpty) return false;

    if (!user.assignedProjectIds.contains(pid)) {
      user.assignedProjectIds = [...user.assignedProjectIds, pid];
    }

    logAudit(
      AuditAction.projectAllocated,
      'Allocated project $pid to ${user.fullName} (${user.employeeCode})',
    );
    notifyListeners();
    return true;
  }

  List<ProjectUpdateItem> projectUpdatesForUser(String userIdOrCode) {
    final user = findUserByIdOrCode(userIdOrCode);
    if (user == null) return const [];
    return user.assignedProjectIds
        .map(
          (pid) => ProjectUpdateItem(
            projectId: pid,
            title: 'Project $pid',
            update:
                'Assigned to ${user.fullName} (${user.role.label}). Site progress tracking active.',
          ),
        )
        .toList();
  }

  List<AuditLog> get pmManagedLogs {
    final pm = currentUser;
    if (pm == null) return const [];

    final managedUserIds = users
        .where((u) =>
            u.id != pm.id &&
            u.role != UserRole.managingDirector &&
            u.role != UserRole.superAdmin)
        .map((u) => u.id)
        .toSet();

    return _auditLogs.where((l) => managedUserIds.contains(l.userId)).toList();
  }

  // ---- Assign Work (Project Manager -> Employee / Client) ----------------
  bool assignWorkToUser({
    required String userIdOrCode,
    required String taskTitle,
    required String description,
  }) {
    final user = findUserByIdOrCode(userIdOrCode);
    if (user == null) return false;

    final task = TaskItem(
      title: taskTitle,
      project: description,
      due: DateTime.now().add(const Duration(days: 2)),
      assignedTo: user.id,
      createdBy: currentUser?.id ?? 'system',
    );
    assignedTasks.insert(0, task);

    _unreadTasks[user.role] = (_unreadTasks[user.role] ?? 0) + 1;

    final list = _roleNotifications[user.role] ?? [];
    list.insert(
      0,
      AppNotification(
        title: 'New Task Assigned',
        body: '$taskTitle — $description',
        timeLabel: 'Just now',
        kind: NotificationKind.task,
        priority: NotificationPriority.high,
      ),
    );
    _roleNotifications[user.role] = list;

    logAudit(
      AuditAction.workAssigned,
      'Assigned task "$taskTitle" to ${user.fullName} (${user.employeeCode})',
    );
    notifyListeners();
    return true;
  }

  // ---- Remote API authentication -----------------------------------------
  UserRole _roleFromApi(String? role) {
    switch ((role ?? '').toLowerCase()) {
      case 'superadmin':
        return UserRole.superAdmin;
      case 'managingdirector':
        return UserRole.managingDirector;
      case 'projectmanager':
        return UserRole.projectManager;
      case 'financeofficer':
        return UserRole.financeOfficer;
      case 'hradmin':
        return UserRole.hrAdmin;
      case 'siteengineer':
        return UserRole.siteEngineer;
      case 'storepurchaseofficer':
        return UserRole.storePurchaseOfficer;
      case 'trainee':
        return UserRole.trainee;
      case 'client':
        return UserRole.client;
      default:
        return UserRole.employee;
    }
  }

  AppUser _userFromApi(Map<String, dynamic> data) {
    final role = _roleFromApi(data['role']?.toString());
    final assigned = data['assignedProjectIds'];
    return AppUser(
      id: data['id']?.toString() ?? '',
      employeeCode: data['employeeCode']?.toString() ?? '',
      fullName: data['fullName']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      mobile: data['mobile']?.toString() ?? '',
      department: data['department']?.toString() ?? '',
      designation: data['designation']?.toString() ?? role.label,
      username: data['username']?.toString() ?? '',
      role: role,
      password: '',
      active: data['active'] != false,
      mfaEnabled: data['mfaEnabled'] != false,
      assignedProjectIds: assigned is List
          ? assigned.map((e) => e.toString()).toList()
          : const [],
      createdBy: data['createdBy']?.toString(),
      approvedBy: data['approvedBy']?.toString(),
      otpVerifiedAt: DateTime.tryParse(data['otpVerifiedAt']?.toString() ?? ''),
      dateOfBirth: DateTime.tryParse(data['dateOfBirth']?.toString() ?? ''),
      homeAddress: data['homeAddress']?.toString(),
      emergencyContactNumber: data['emergencyContactNumber']?.toString(),
      emergencyContactAddress: data['emergencyContactAddress']?.toString(),
      socialMediaLinks: data['socialMediaLinks']?.toString(),
    );
  }

  Future<String?> loginRemote(String identifier, String password,
      {bool clientPortal = false}) async {
    try {
      final result = clientPortal
          ? await api.loginClient(identifier: identifier, password: password)
          : await api.loginEmployee(identifier: identifier, password: password);
      if (result['requiresOtp'] == true) {
        _pendingIdentifier = identifier;
        _pendingOtpUser = AppUser(
          id: '',
          employeeCode: '',
          fullName: '',
          email: result['email']?.toString() ?? '',
          mobile: '',
          department: '',
          designation: '',
          username: identifier,
          role: clientPortal ? UserRole.client : UserRole.employee,
          password: '',
        );
        notifyListeners();
        return null;
      }
      final token = result['token']?.toString();
      final user = result['user'];
      if (token == null || user is! Map<String, dynamic>) {
        return 'Invalid login response from server.';
      }
      await api.saveToken(token);
      currentUser = _userFromApi(user);
      loggedIn = true;
      refreshNotificationsRemote();
      _pendingOtpUser = null;
      _pendingIdentifier = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to connect to the server. Check that Spring Boot and PostgreSQL are running.';
    }
  }

  Future<String?> verifyOtpRemote(String otp) async {
    final identifier = _pendingIdentifier;
    if (identifier == null) return 'No login in progress.';
    try {
      final result = await api.verifyOtp(identifier: identifier, otp: otp);
      final token = result['token']?.toString();
      final user = result['user'];
      if (token == null || user is! Map<String, dynamic>) {
        return 'Invalid OTP response from server.';
      }
      await api.saveToken(token);
      currentUser = _userFromApi(user);
      loggedIn = true;
      refreshNotificationsRemote();
      _pendingOtpUser = null;
      _pendingIdentifier = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to verify OTP. Check the backend connection.';
    }
  }

  Future<String?> resendOtpRemote() async {
    final identifier = _pendingIdentifier;
    if (identifier == null) return 'No login in progress.';
    try {
      await api.resendOtp(identifier: identifier);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to resend OTP. Check the backend connection.';
    }
  }

  // ---- Login / 12-hour OTP Flow ------------------------------------------
  AppUser? _findUser(String identifier) {
    final id = identifier.trim().toLowerCase();
    for (final u in users) {
      if (u.employeeCode.toLowerCase() == id ||
          u.username.toLowerCase() == id ||
          u.mobile.toLowerCase() == id ||
          u.email.toLowerCase() == id) {
        return u;
      }
    }
    return null;
  }

  String? login(
    String identifier,
    String password, {
    bool clientPortal = false,
  }) {
    final found = _findUser(identifier);
    if (found == null) return 'Account not found.';
    if (clientPortal && found.role != UserRole.client) {
      return 'Not a client account. Use Employee Login.';
    }
    if (!clientPortal && found.role == UserRole.client) {
      return 'Client accounts must use Client Login.';
    }
    if (!found.active) return 'Account is deactivated.';
    if (found.password != password) return 'Invalid credentials.';

    if (found.mfaEnabled && !found.isOtpValidWithin12Hours) {
      _pendingOtpUser = found;
      notifyListeners();
      return null;
    }

    currentUser = found;
    loggedIn = true;
    _pendingOtpUser = null;
    logAudit(AuditAction.login, 'User logged in with password');
    notifyListeners();
    return null;
  }

  String? verifyOtp(String otp) {
    final user = _pendingOtpUser;
    if (user == null) return 'No login in progress.';
    if (otp.trim() != '123456') {
      return 'Invalid OTP. Please check your email.';
    }
    user.otpVerifiedAt = DateTime.now();
    currentUser = user;
    loggedIn = true;
    _pendingOtpUser = null;
    logAudit(AuditAction.login, 'User verified email OTP and logged in');
    notifyListeners();
    return null;
  }

  void cancelOtp() {
    _pendingOtpUser = null;
    notifyListeners();
  }

  String? resendOtp() {
    if (_pendingOtpUser == null) return 'No login in progress.';
    return null;
  }

  void logout() {
    if (currentUser != null) {
      logAudit(AuditAction.logout, 'User logged out');
    }
    loggedIn = false;
    currentUser = null;
    _pendingOtpUser = null;
    notifyListeners();
  }
}

final AppState appState = AppState();
