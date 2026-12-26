package com.knrdreamhomes.erp.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.LocalDate;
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

  @Column(nullable = false)
  private String designation;

  @Column(unique = true, nullable = false)
  private String username;

  @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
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

  @JdbcTypeCode(SqlTypes.ARRAY)
  @Column(name = "assigned_project_ids", columnDefinition = "text[]")
  private String[] assignedProjectIds = new String[0];

  @Column(name = "created_by")
  private String createdBy;

  @Column(name = "approved_by")
  private String approvedBy;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  @Column(name = "date_of_birth")
  private LocalDate dateOfBirth;

  @Column(name = "home_address")
  private String homeAddress;

  @Column(name = "emergency_contact_number")
  private String emergencyContactNumber;

  @Column(name = "emergency_contact_address")
  private String emergencyContactAddress;

  @Column(name = "social_media_links")
  private String socialMediaLinks;

  @Column(name = "profile_image_url")
  private String profileImageUrl;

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

  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String createdBy) { this.createdBy = createdBy; }

  public String getApprovedBy() { return approvedBy; }
  public void setApprovedBy(String approvedBy) { this.approvedBy = approvedBy; }

  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

  public LocalDate getDateOfBirth() { return dateOfBirth; }
  public void setDateOfBirth(LocalDate dateOfBirth) { this.dateOfBirth = dateOfBirth; }

  public String getHomeAddress() { return homeAddress; }
  public void setHomeAddress(String homeAddress) { this.homeAddress = homeAddress; }

  public String getEmergencyContactNumber() { return emergencyContactNumber; }
  public void setEmergencyContactNumber(String emergencyContactNumber) { this.emergencyContactNumber = emergencyContactNumber; }

  public String getEmergencyContactAddress() { return emergencyContactAddress; }
  public void setEmergencyContactAddress(String emergencyContactAddress) { this.emergencyContactAddress = emergencyContactAddress; }

  public String getSocialMediaLinks() { return socialMediaLinks; }
  public void setSocialMediaLinks(String socialMediaLinks) { this.socialMediaLinks = socialMediaLinks; }

  public String getProfileImageUrl() { return profileImageUrl; }
  public void setProfileImageUrl(String profileImageUrl) { this.profileImageUrl = profileImageUrl; }
}