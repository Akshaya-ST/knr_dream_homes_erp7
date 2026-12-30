package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.AttendanceRecord;
import com.knrdreamhomes.erp.model.AttendanceRegularizationRequest;
import com.knrdreamhomes.erp.model.LeaveRequest;
import com.knrdreamhomes.erp.model.LeaveBalance;
import com.knrdreamhomes.erp.model.LeaveBalanceTransaction;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.AttendanceRecordRepository;
import com.knrdreamhomes.erp.repository.AttendanceRegularizationRepository;
import com.knrdreamhomes.erp.repository.LeaveRequestRepository;
import com.knrdreamhomes.erp.repository.LeaveBalanceRepository;
import com.knrdreamhomes.erp.repository.LeaveBalanceTransactionRepository;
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
  private final AttendanceRegularizationRepository regularizations;
  private final LeaveRequestRepository leaves;
  private final LeaveBalanceRepository leaveBalances;
  private final LeaveBalanceTransactionRepository leaveTransactions;
  private final UserRepository users;
  private final NotificationService notifications;

  public HrService(AttendanceRecordRepository attendance, AttendanceRegularizationRepository regularizations,
      LeaveRequestRepository leaves, LeaveBalanceRepository leaveBalances,
      LeaveBalanceTransactionRepository leaveTransactions, UserRepository users, NotificationService notifications) {
    this.attendance = attendance;
    this.regularizations = regularizations;
    this.leaves = leaves;
    this.leaveBalances = leaveBalances;
    this.leaveTransactions = leaveTransactions;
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


  public List<AttendanceRegularizationRequest> listRegularizations(String requesterId, boolean hrView) {
    return hrView ? regularizations.findAllByOrderByCreatedAtDesc()
        : regularizations.findByUserIdOrderByCreatedAtDesc(requesterId);
  }

  @Transactional
  public AttendanceRegularizationRequest requestRegularization(
      AttendanceRegularizationRequest input, String userId) {
    User employee = users.findById(userId)
        .orElseThrow(() -> new NoSuchElementException("Employee not found"));
    if ("client".equals(employee.getRole()) || !employee.isActive())
      throw new SecurityException("Only active employees can request attendance corrections");
    if (input.getAttendanceDate() == null)
      throw new IllegalArgumentException("Attendance date is required");
    if (input.getAttendanceDate().isAfter(LocalDate.now()))
      throw new IllegalArgumentException("Attendance cannot be corrected for a future date");
    if (input.getRequestedCheckIn() == null && input.getRequestedCheckOut() == null)
      throw new IllegalArgumentException("Provide a requested check-in or check-out time");
    if (input.getRequestedCheckIn() != null
        && !input.getRequestedCheckIn().toLocalDate().equals(input.getAttendanceDate()))
      throw new IllegalArgumentException("Check-in must be on the attendance date");
    if (input.getRequestedCheckOut() != null
        && !input.getRequestedCheckOut().toLocalDate().equals(input.getAttendanceDate()))
      throw new IllegalArgumentException("Check-out must be on the attendance date");
    if (input.getRequestedCheckIn() != null && input.getRequestedCheckOut() != null
        && input.getRequestedCheckOut().isBefore(input.getRequestedCheckIn()))
      throw new IllegalArgumentException("Check-out cannot be earlier than check-in");
    if (input.getReason() == null || input.getReason().isBlank() || input.getReason().trim().length() > 1000)
      throw new IllegalArgumentException("A reason of up to 1000 characters is required");
    if (regularizations.existsByUserIdAndAttendanceDateAndStatus(userId, input.getAttendanceDate(), "PENDING"))
      throw new IllegalArgumentException("A pending request already exists for this date");

    AttendanceRegularizationRequest request = new AttendanceRegularizationRequest();
    request.setId("AR-" + UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase());
    request.setUserId(userId);
    request.setAttendanceDate(input.getAttendanceDate());
    request.setRequestedCheckIn(input.getRequestedCheckIn());
    request.setRequestedCheckOut(input.getRequestedCheckOut());
    request.setReason(input.getReason().trim());
    request.setStatus("PENDING");
    request.setCreatedAt(LocalDateTime.now());
    request.setUpdatedAt(LocalDateTime.now());
    AttendanceRegularizationRequest saved = regularizations.save(request);
    notifications.notifyRole("hrAdmin", "Attendance correction requested",
        employee.getFullName() + " requested an attendance correction for " + input.getAttendanceDate() + ".",
        "hr", "normal");
    return saved;
  }

  @Transactional
  public AttendanceRegularizationRequest decideRegularization(
      String id, String decision, String remarks, String reviewerId) {
    AttendanceRegularizationRequest request = regularizations.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Attendance request not found"));
    if (!"PENDING".equals(request.getStatus()))
      throw new IllegalArgumentException("Only pending attendance requests can be reviewed");
    String status = normalize(decision);
    if (!Set.of("APPROVED", "REJECTED").contains(status))
      throw new IllegalArgumentException("Decision must be APPROVED or REJECTED");
    if (remarks != null && remarks.trim().length() > 1000)
      throw new IllegalArgumentException("Reviewer remarks must be 1000 characters or fewer");
    if ("REJECTED".equals(status) && (remarks == null || remarks.isBlank()))
      throw new IllegalArgumentException("A reason is required when rejecting a request");

    if ("APPROVED".equals(status)) {
      AttendanceRecord record = attendance
          .findByUserIdAndAttendanceDate(request.getUserId(), request.getAttendanceDate())
          .orElseGet(AttendanceRecord::new);
      if (record.getId() == null) {
        record.setId("ATT-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase());
        record.setUserId(request.getUserId());
        record.setAttendanceDate(request.getAttendanceDate());
        record.setStatus("PRESENT");
        record.setCreatedAt(LocalDateTime.now());
      }
      if (request.getRequestedCheckIn() != null) record.setCheckIn(request.getRequestedCheckIn());
      if (request.getRequestedCheckOut() != null) record.setCheckOut(request.getRequestedCheckOut());
      if (record.getCheckIn() != null && record.getCheckOut() != null
          && record.getCheckOut().isBefore(record.getCheckIn()))
        throw new IllegalArgumentException("Approved times would make check-out earlier than check-in");
      record.setStatus("PRESENT");
      String audit = "Attendance regularization " + request.getId() + " approved by " + reviewerId;
      String existing = record.getRemarks() == null ? "" : record.getRemarks().trim();
      record.setRemarks(existing.isEmpty() ? audit : existing + " | " + audit);
      record.setMarkedBy(reviewerId);
      record.setUpdatedAt(LocalDateTime.now());
      attendance.save(record);
    }
    request.setStatus(status);
    request.setReviewerId(reviewerId);
    request.setReviewerRemarks(remarks == null ? "" : remarks.trim());
    request.setReviewedAt(LocalDateTime.now());
    request.setUpdatedAt(LocalDateTime.now());
    AttendanceRegularizationRequest saved = regularizations.save(request);
    notifications.notifyUser(request.getUserId(), "Attendance request " + status.toLowerCase(Locale.ROOT),
        "Your attendance correction request for " + request.getAttendanceDate() + " was "
            + status.toLowerCase(Locale.ROOT) + ".",
        "hr", "normal");
    return saved;
  }


  private static final Set<String> BALANCED_LEAVE_TYPES = Set.of("CASUAL", "SICK", "EARNED");

  public List<LeaveBalance> listLeaveBalances(String requesterId, boolean hrView, int year) {
    return hrView ? leaveBalances.findByLeaveYearOrderByUserIdAscLeaveTypeAsc(year)
        : leaveBalances.findByUserIdAndLeaveYearOrderByLeaveTypeAsc(requesterId, year);
  }

  public List<LeaveBalanceTransaction> listLeaveBalanceTransactions(
      String requesterId, boolean hrView, int year) {
    if (hrView) {
      return leaveTransactions.findAll().stream()
          .filter(tx -> tx.getLeaveYear() == year)
          .sorted((a, b) -> b.getCreatedAt().compareTo(a.getCreatedAt())).toList();
    }
    return leaveTransactions.findByUserIdAndLeaveYearOrderByCreatedAtDesc(requesterId, year);
  }

  @Transactional
  public LeaveBalance saveLeaveEntitlement(String userId, int year, String type,
      int entitledDays, String updatedBy) {
    User employee = users.findById(userId)
        .orElseThrow(() -> new NoSuchElementException("Employee not found"));
    if ("client".equals(employee.getRole()) || !employee.isActive())
      throw new IllegalArgumentException("Leave balances can only be assigned to active employees");
    String normalizedType = normalize(type);
    if (!BALANCED_LEAVE_TYPES.contains(normalizedType))
      throw new IllegalArgumentException("Only CASUAL, SICK and EARNED leave have managed balances");
    if (year < 2000 || year > 2100 || entitledDays < 0 || entitledDays > 365)
      throw new IllegalArgumentException("Provide a valid year and entitlement between 0 and 365 days");
    LeaveBalance balance = leaveBalances.findByUserIdAndLeaveYearAndLeaveType(userId, year, normalizedType)
        .orElseGet(LeaveBalance::new);
    if (entitledDays < balance.getUsedDays())
      throw new IllegalArgumentException("Entitlement cannot be lower than days already used");
    balance.setUserId(userId);
    balance.setLeaveYear(year);
    balance.setLeaveType(normalizedType);
    balance.setEntitledDays(entitledDays);
    balance.setUpdatedBy(updatedBy);
    balance.setUpdatedAt(LocalDateTime.now());
    return leaveBalances.save(balance);
  }

  private void deductApprovedLeave(LeaveRequest leave, String reviewerId) {
    if (!BALANCED_LEAVE_TYPES.contains(leave.getLeaveType())) return;
    int year = leave.getFromDate().getYear();
    if (leave.getToDate().getYear() != year)
      throw new IllegalArgumentException("A paid leave request cannot cross calendar years; split it into separate requests");
    int days = (int) (java.time.temporal.ChronoUnit.DAYS.between(
        leave.getFromDate(), leave.getToDate()) + 1);
    LeaveBalance balance = leaveBalances.findByUserIdAndLeaveYearAndLeaveType(
        leave.getUserId(), year, leave.getLeaveType())
        .orElseThrow(() -> new IllegalArgumentException(
            "HR has not configured the " + leave.getLeaveType() + " leave balance for " + year));
    if (balance.getRemainingDays() < days)
      throw new IllegalArgumentException("Insufficient " + leave.getLeaveType()
          + " leave balance. Available: " + balance.getRemainingDays() + " days; requested: " + days);
    balance.setUsedDays(balance.getUsedDays() + days);
    balance.setUpdatedBy(reviewerId);
    balance.setUpdatedAt(LocalDateTime.now());
    leaveBalances.save(balance);

    LeaveBalanceTransaction transaction = new LeaveBalanceTransaction();
    transaction.setUserId(leave.getUserId());
    transaction.setLeaveRequestId(leave.getId());
    transaction.setLeaveYear(year);
    transaction.setLeaveType(leave.getLeaveType());
    transaction.setDaysChanged(-days);
    transaction.setBalanceAfter(balance.getRemainingDays());
    transaction.setDescription("Approved leave " + leave.getId() + " (" +
        leave.getFromDate() + " to " + leave.getToDate() + ")");
    transaction.setCreatedBy(reviewerId);
    transaction.setCreatedAt(LocalDateTime.now());
    leaveTransactions.save(transaction);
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
    if ("APPROVED".equals(status)) deductApprovedLeave(leave, reviewerId);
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
