import 'dart:typed_data';

enum ProjectStatus {
  planning('PLANNING'),
  ongoing('ONGOING'),
  completed('COMPLETED');

  const ProjectStatus(this.label);
  final String label;
}

enum NotificationKind { stock, approval, task, lead, milestone }

enum NotificationPriority { normal, high }

class AppNotification {
  AppNotification({
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.kind,
    required this.priority,
    this.id,
    this.createdAt,
    this.read = false,
  });

  final int? id;
  final DateTime? createdAt;
  final String title;
  final String body;
  final String timeLabel;
  final NotificationKind kind;
  final NotificationPriority priority;
  bool read;
}

enum AuditAction {
  login,
  logout,
  profileUpdated,
  userCreated,
  userUpdated,
  auditDeleted,
  failedLogin,
  accessDenied,
  projectAllocated,
  workAssigned,
  approval,
  rejection,
}

class AuditLog {
  AuditLog({
    required this.id,
    required this.userId,
    required this.actorName,
    required this.action,
    required this.detail,
    required this.timestamp,
  });

  final String id;
  final String userId;
  final String actorName;
  final AuditAction action;
  final String detail;
  final DateTime timestamp;
}

enum UserRole {
  superAdmin('System Admin', 100),
  managingDirector('Managing Director / Owner', 90),
  projectManager('Project Manager', 70),
  financeOfficer('Finance Officer', 60),
  hrAdmin('HR Admin', 60),
  siteEngineer('Site Engineer', 50),
  storePurchaseOfficer('Stock / Purchase Officer', 45),
  trainee('Trainee', 20),
  employee('Employee / Staff', 10),
  client('Client', 0);

  const UserRole(this.label, this.hierarchyLevel);
  final String label;
  final int hierarchyLevel;

  bool get isEmployee => this != UserRole.client;
}

class AppUser {
  AppUser({
    required this.id,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.department,
    required this.designation,
    required this.username,
    required this.role,
    required this.password,
    this.active = true,
    this.mfaEnabled = true,
    List<String>? assignedProjectIds,
    this.approvalValueLimit = 0,
    this.createdBy,
    this.approvedBy,
    this.createdAt,
    this.otpVerifiedAt,
    this.dateOfBirth,
    this.homeAddress,
    this.emergencyContactNumber,
    this.emergencyContactAddress,
    this.socialMediaLinks,
    this.profileImageBytes,
  }) : assignedProjectIds = List<String>.from(assignedProjectIds ?? const []);

  final String id;
  final String employeeCode;
  String fullName;
  String email;
  String mobile;
  final String department;
  final String designation;
  final String username;
  final UserRole role;
  final String password;
  final bool active;
  final bool mfaEnabled;
  List<String> assignedProjectIds;
  final int approvalValueLimit;
  final String? createdBy;
  final String? approvedBy;
  final DateTime? createdAt;
  DateTime? otpVerifiedAt;

  DateTime? dateOfBirth;
  String? homeAddress;
  String? emergencyContactNumber;
  String? emergencyContactAddress;
  String? socialMediaLinks;
  Uint8List? profileImageBytes;

  String get displayRole => role.label;

  bool get isOtpValidWithin12Hours {
    if (otpVerifiedAt == null) return false;
    return DateTime.now().difference(otpVerifiedAt!) <
        const Duration(hours: 12);
  }
}

class ProjectUpdateItem {
  ProjectUpdateItem({
    required this.projectId,
    required this.title,
    required this.update,
  });

  final String projectId;
  final String title;
  final String update;
}

enum ApprovalRequestStatus {
  pending('PENDING'),
  approved('PROCEEDED'),
  terminated('TERMINATED'),
  needReview('NEED REVIEW');

  const ApprovalRequestStatus(this.label);
  final String label;
}

class ApprovalRequest {
  ApprovalRequest({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.title,
    required this.message,
    required this.timestamp,
    this.amount = 0,
    this.attachments = const [],
    this.status = ApprovalRequestStatus.pending,
    this.responseReason = '',
  });

  final String id;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String title;
  final String message;
  final DateTime timestamp;
  final int amount;
  final List<String> attachments;
  ApprovalRequestStatus status;
  String responseReason;
}

class TaskItem {
  TaskItem({
    required this.title,
    required this.project,
    required this.due,
    this.done = false,
    this.assignedTo = 'seed',
    this.createdBy = 'seed',
  });

  final String title;
  final String project;
  final DateTime due;
  bool done;
  final String assignedTo;
  final String createdBy;
}
