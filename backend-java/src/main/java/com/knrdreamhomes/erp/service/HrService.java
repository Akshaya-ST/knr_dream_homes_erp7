package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.AttendanceRecord;
import com.knrdreamhomes.erp.model.LeaveRequest;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.AttendanceRecordRepository;
import com.knrdreamhomes.erp.repository.LeaveRequestRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;
import java.util.NoSuchElementException;
import java.util.Set;
import java.util.UUID;

@Service
public class HrService {
  private static final Set<String> ATTENDANCE_STATUSES =
      Set.of("PRESENT", "ABSENT", "HALF_DAY", "ON_LEAVE");
  private static final Set<String> LEAVE_TYPES =
      Set.of("CASUAL", "SICK", "EARNED", "UNPAID", "OTHER");

  private final AttendanceRecordRepository attendance;
  private final LeaveRequestRepository leaves;
  private final UserRepository users;
  private final NotificationService notifications;

  public HrService(AttendanceRecordRepository attendance, LeaveRequestRepository leaves,
      UserRepository users, NotificationService notifications) {
    this.attendance = attendance;
    this.leaves = leaves;
    this.users = users;
    this.notifications = notifications;
  }

  public List<AttendanceRecord> listAttendance(LocalDate date) {
    return attendance.findByAttendanceDateOrderByUserIdAsc(date);
  }

  public List<AttendanceRecord> myAttendance(String userId, LocalDate from, LocalDate to) {
    validateRange(from, to);
    return attendance.findByUserIdAndAttendanceDateBetweenOrderByAttendanceDateDesc(userId, from, to);
  }

  public List<AttendanceRecord> attendanceReport(LocalDate from, LocalDate to) {
    validateRange(from, to);
    return attendance.findByAttendanceDateBetweenOrderByAttendanceDateAscUserIdAsc(from, to);
  }

  @Transactional
  public AttendanceRecord markAttendance(AttendanceRecord request, String markedBy) {
    if (request.getUserId() == null || request.getUserId().isBlank())
      throw new IllegalArgumentException("Employee is required");
    User employee = users.findById(request.getUserId())
        .orElseThrow(() -> new NoSuchElementException("Employee not found"));
    if ("client".equals(employee.getRole()) || !employee.isActive())
      throw new IllegalArgumentException("Attendance can only be recorded for an active employee account");
    if (request.getAttendanceDate() == null)
      throw new IllegalArgumentException("Attendance date is required");
    String status = normalize(request.getStatus());
    if (!ATTENDANCE_STATUSES.contains(status))
      throw new IllegalArgumentException("Status must be PRESENT, ABSENT, HALF_DAY or ON_LEAVE");
    if (request.getCheckIn() != null && request.getCheckOut() != null
        && request.getCheckOut().isBefore(request.getCheckIn()))
      throw new IllegalArgumentException("Check-out cannot be earlier than check-in");

    AttendanceRecord record = attendance
        .findByUserIdAndAttendanceDate(request.getUserId(), request.getAttendanceDate())
        .orElseGet(AttendanceRecord::new);
    boolean isNew = record.getId() == null;
    if (isNew) {
      record.setId("ATT-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase());
      record.setCreatedAt(LocalDateTime.now());
    }
    record.setUserId(request.getUserId());
    record.setAttendanceDate(request.getAttendanceDate());
    record.setStatus(status);
    if (request.getCheckIn() != null) record.setCheckIn(request.getCheckIn());
    if (request.getCheckOut() != null) record.setCheckOut(request.getCheckOut());
    if (request.getRemarks() != null) record.setRemarks(request.getRemarks());
    record.setMarkedBy(markedBy);
    record.setUpdatedAt(LocalDateTime.now());
    AttendanceRecord saved = attendance.save(record);
    notifications.notifyUser(employee.getId(), "Attendance updated",
        "Your attendance for " + request.getAttendanceDate() + " was marked " + status + ".",
        "hr", "normal");
    return saved;
  }

  public List<LeaveRequest> listLeaveRequests(String requesterId, boolean hrView) {
    return hrView ? leaves.findAllByOrderByAppliedAtDesc()
        : leaves.findByUserIdOrderByAppliedAtDesc(requesterId);
  }

  @Transactional
  public LeaveRequest applyLeave(LeaveRequest request, String userId) {
    User employee = users.findById(userId)
        .orElseThrow(() -> new NoSuchElementException("Employee not found"));
    if ("client".equals(employee.getRole()) || !employee.isActive())
      throw new SecurityException("Only active employee accounts can apply for leave");
    if (request.getFromDate() == null || request.getToDate() == null)
      throw new IllegalArgumentException("Leave start and end dates are required");
    if (request.getToDate().isBefore(request.getFromDate()))
      throw new IllegalArgumentException("Leave end date cannot be before start date");
    if (request.getReason() == null || request.getReason().isBlank())
      throw new IllegalArgumentException("Leave reason is required");
    String type = normalize(request.getLeaveType());
    if (!LEAVE_TYPES.contains(type))
      throw new IllegalArgumentException("Leave type must be CASUAL, SICK, EARNED, UNPAID or OTHER");
    LeaveRequest leave = new LeaveRequest();
    leave.setId("LEV-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase());
    leave.setUserId(userId);
    leave.setLeaveType(type);
    leave.setFromDate(request.getFromDate());
    leave.setToDate(request.getToDate());
    leave.setReason(request.getReason().trim());
    leave.setStatus("PENDING");
    leave.setAppliedAt(LocalDateTime.now());
    LeaveRequest saved = leaves.save(leave);
    notifications.notifyRole("hrAdmin", "New leave request",
        employee.getFullName() + " submitted a leave request from " + request.getFromDate()
            + " to " + request.getToDate() + ".",
        "hr", "normal");
    notifications.notifyRole("managingDirector", "New leave request",
        employee.getFullName() + " submitted a leave request.",
        "hr", "normal");
    return saved;
  }

  @Transactional
  public LeaveRequest decideLeave(String id, String decision, String reason, String reviewerId) {
    LeaveRequest leave = leaves.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Leave request not found"));
    if (!"PENDING".equals(leave.getStatus()))
      throw new IllegalArgumentException("Only pending leave requests can be reviewed");
    String status = normalize(decision);
    if (!Set.of("APPROVED", "REJECTED").contains(status))
      throw new IllegalArgumentException("Decision must be APPROVED or REJECTED");
    if ("REJECTED".equals(status) && (reason == null || reason.isBlank()))
      throw new IllegalArgumentException("A reason is required when rejecting a leave request");
    leave.setStatus(status);
    leave.setReviewerId(reviewerId);
    leave.setReviewReason(reason == null ? "" : reason.trim());
    leave.setReviewedAt(LocalDateTime.now());
    LeaveRequest saved = leaves.save(leave);
    notifications.notifyUser(leave.getUserId(), "Leave request " + status.toLowerCase(Locale.ROOT),
        "Your leave request from " + leave.getFromDate() + " to " + leave.getToDate()
            + " was " + status.toLowerCase(Locale.ROOT) + ".",
        "hr", "normal");
    return saved;
  }

  private static String normalize(String value) {
    return value == null ? "" : value.trim().toUpperCase(Locale.ROOT).replace(' ', '_');
  }

  private static void validateRange(LocalDate from, LocalDate to) {
    if (from == null || to == null) throw new IllegalArgumentException("Date range is required");
    if (to.isBefore(from)) throw new IllegalArgumentException("End date cannot be before start date");
  }
}
