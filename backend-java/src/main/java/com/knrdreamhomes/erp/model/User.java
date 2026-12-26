package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "users")
public class User {
  @Id
  private String id;

  @Column(name = "employee_code", unique = true, nullable = false)
  private String employeeCode;

  @Column(name = "full_name", nullable = false)
  private String fullName;

  @Column(unique = true, nullable = false)
  private String email;

  private String mobile;
  private String department;
  private String designation;

  @Column(unique = true, nullable = false)
  private String username;

  @Column(name = "password_hash", nullable = false)
  private String passwordHash;

  @Column(nullable = false)
  private String role;

  private boolean active = true;

  @Column(name = "mfa_enabled")
  private boolean mfaEnabled = true;

  @Column(name = "otp_verified_at")
  private LocalDateTime otpVerifiedAt;

  @Column(name = "approval_value_limit")
  private long approvalValueLimit;

  @Column(name = "assigned_project_ids", columnDefinition = "text[]")
  private String[] assignedProjectIds;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  // ---- Getters & Setters ----
  public String getId() { return id; }
  public void setId(String id) { this.id = id; }

  public String getEmployeeCode() { return employeeCode; }
  public void setEmployeeCode(String employeeCode) { this.employeeCode = employeeCode; }

  public String getFullName() { return fullName; }
  public void setFullName(String fullName) { this.fullName = fullName; }

  public String getEmail() { return email; }
  public void setEmail(String email) { this.email = email; }

  public String getMobile() { return mobile; }
  public void setMobile(String mobile) { this.mobile = mobile; }

  public String getDepartment() { return department; }
  public void setDepartment(String department) { this.department = department; }

  public String getDesignation() { return designation; }
  public void setDesignation(String designation) { this.designation = designation; }

  public String getUsername() { return username; }
  public void setUsername(String username) { this.username = username; }

  public String getPasswordHash() { return passwordHash; }
  public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }

  public String getRole() { return role; }
  public void setRole(String role) { this.role = role; }

  public boolean isActive() { return active; }
  public void setActive(boolean active) { this.active = active; }

  public boolean isMfaEnabled() { return mfaEnabled; }
  public void setMfaEnabled(boolean mfaEnabled) { this.mfaEnabled = mfaEnabled; }

  public LocalDateTime getOtpVerifiedAt() { return otpVerifiedAt; }
  public void setOtpVerifiedAt(LocalDateTime otpVerifiedAt) { this.otpVerifiedAt = otpVerifiedAt; }

  public long getApprovalValueLimit() { return approvalValueLimit; }
  public void setApprovalValueLimit(long approvalValueLimit) { this.approvalValueLimit = approvalValueLimit; }

  public String[] getAssignedProjectIds() { return assignedProjectIds; }
  public void setAssignedProjectIds(String[] assignedProjectIds) { this.assignedProjectIds = assignedProjectIds; }

  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}