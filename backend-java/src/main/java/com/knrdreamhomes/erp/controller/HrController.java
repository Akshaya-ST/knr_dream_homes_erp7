package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.AttendanceRecord;
import com.knrdreamhomes.erp.model.LeaveRequest;
import com.knrdreamhomes.erp.service.HrService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/hr")
public class HrController {
  private final HrService hr;
  private final RbacService rbac;

  public HrController(HrService hr, RbacService rbac) {
    this.hr = hr;
    this.rbac = rbac;
  }

  @GetMapping("/attendance")
  public List<AttendanceRecord> attendance(
      @RequestParam(required = false)
      @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "view");
    return hr.listAttendance(date == null ? LocalDate.now() : date);
  }

  @GetMapping("/attendance/report")
  public List<AttendanceRecord> attendanceReport(
      @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "view");
    return hr.attendanceReport(from, to);
  }

  @GetMapping("/attendance/me")
  public List<AttendanceRecord> myAttendance(
      @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
      Authentication auth) {
    return hr.myAttendance(SecurityUtils.userId(auth), from, to);
  }

  @PostMapping("/attendance")
  public ResponseEntity<AttendanceRecord> markAttendance(
      @RequestBody AttendanceRecord request, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "edit");
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(hr.markAttendance(request, SecurityUtils.userId(auth)));
  }


  @GetMapping("/attendance/regularization")
  public List<com.knrdreamhomes.erp.model.AttendanceRegularizationRequest> regularizationRequests(Authentication auth) {
    String role = SecurityUtils.role(auth);
    boolean hrView = rbac.hasPermission(role, "hr", "view");
    return hr.listRegularizations(SecurityUtils.userId(auth), hrView);
  }

  @PostMapping("/attendance/regularization")
  public ResponseEntity<com.knrdreamhomes.erp.model.AttendanceRegularizationRequest> requestRegularization(
      @RequestBody com.knrdreamhomes.erp.model.AttendanceRegularizationRequest request, Authentication auth) {
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(hr.requestRegularization(request, SecurityUtils.userId(auth)));
  }

  @PatchMapping("/attendance/regularization/{id}/decision")
  public com.knrdreamhomes.erp.model.AttendanceRegularizationRequest decideRegularization(
      @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "approve");
    return hr.decideRegularization(id, body.get("status"), body.get("remarks"), SecurityUtils.userId(auth));
  }


  @GetMapping("/leave-balances")
  public List<com.knrdreamhomes.erp.model.LeaveBalance> leaveBalances(
      @RequestParam(required = false) Integer year, Authentication auth) {
    String role = SecurityUtils.role(auth);
    boolean hrView = rbac.hasPermission(role, "hr", "view");
    return hr.listLeaveBalances(SecurityUtils.userId(auth), hrView,
        year == null ? LocalDate.now().getYear() : year);
  }

  @GetMapping("/leave-balances/transactions")
  public List<com.knrdreamhomes.erp.model.LeaveBalanceTransaction> leaveBalanceTransactions(
      @RequestParam(required = false) Integer year, Authentication auth) {
    String role = SecurityUtils.role(auth);
    boolean hrView = rbac.hasPermission(role, "hr", "view");
    return hr.listLeaveBalanceTransactions(SecurityUtils.userId(auth), hrView,
        year == null ? LocalDate.now().getYear() : year);
  }

  @PatchMapping("/leave-balances")
  public com.knrdreamhomes.erp.model.LeaveBalance saveLeaveBalance(
      @RequestBody Map<String, Object> body, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "edit");
    String userId = String.valueOf(body.getOrDefault("userId", ""));
    String leaveType = String.valueOf(body.getOrDefault("leaveType", ""));
    int year = Integer.parseInt(String.valueOf(body.getOrDefault("year", LocalDate.now().getYear())));
    int entitledDays = Integer.parseInt(String.valueOf(body.getOrDefault("entitledDays", -1)));
    return hr.saveLeaveEntitlement(userId, year, leaveType, entitledDays, SecurityUtils.userId(auth));
  }

  @GetMapping("/leave-requests")
  public List<LeaveRequest> leaveRequests(Authentication auth) {
    String role = SecurityUtils.role(auth);
    boolean hrView = rbac.hasPermission(role, "hr", "view");
    return hr.listLeaveRequests(SecurityUtils.userId(auth), hrView);
  }

  @PostMapping("/leave-requests")
  public ResponseEntity<LeaveRequest> applyLeave(
      @RequestBody LeaveRequest request, Authentication auth) {
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(hr.applyLeave(request, SecurityUtils.userId(auth)));
  }

  @PatchMapping("/leave-requests/{id}/decision")
  public LeaveRequest decideLeave(
      @PathVariable String id, @RequestBody Map<String, String> body,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "hr", "approve");
    return hr.decideLeave(id, body.get("status"), body.get("reason"), SecurityUtils.userId(auth));
  }
}
