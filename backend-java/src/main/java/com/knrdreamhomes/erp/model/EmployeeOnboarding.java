package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "employee_onboarding")
public class EmployeeOnboarding {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "user_id", nullable = false, unique = true, length = 20)
  private String userId;
  @Column(name = "employee_name", nullable = false, length = 120)
  private String employeeName;
  @Column(name = "start_date", nullable = false)
  private LocalDate startDate;
  @Column(name = "employment_type", nullable = false, length = 30)
  private String employmentType;
  @Column(nullable = false, length = 20)
  private String status = "IN_PROGRESS";
  @Column(name = "identity_verified", nullable = false)
  private boolean identityVerified;
  @Column(name = "address_verified", nullable = false)
  private boolean addressVerified;
  @Column(name = "education_verified", nullable = false)
  private boolean educationVerified;
  @Column(name = "bank_details_collected", nullable = false)
  private boolean bankDetailsCollected;
  @Column(name = "policy_acknowledged", nullable = false)
  private boolean policyAcknowledged;
  @Column(name = "orientation_completed", nullable = false)
  private boolean orientationCompleted;
  @Column(name = "equipment_issued", nullable = false)
  private boolean equipmentIssued;
  @Column(length = 1000)
  private String notes;
  @Column(name = "created_by", nullable = false, length = 20)
  private String createdBy;
  @Column(name = "updated_by", nullable = false, length = 20)
  private String updatedBy;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();
  @Column(name = "updated_at", nullable = false)
  private LocalDateTime updatedAt = LocalDateTime.now();

  public Long getId() { return id; }
  public void setId(Long value) { id = value; }
  public String getUserId() { return userId; }
  public void setUserId(String value) { userId = value; }
  public String getEmployeeName() { return employeeName; }
  public void setEmployeeName(String value) { employeeName = value; }
  public LocalDate getStartDate() { return startDate; }
  public void setStartDate(LocalDate value) { startDate = value; }
  public String getEmploymentType() { return employmentType; }
  public void setEmploymentType(String value) { employmentType = value; }
  public String getStatus() { return status; }
  public void setStatus(String value) { status = value; }
  public boolean isIdentityVerified() { return identityVerified; }
  public void setIdentityVerified(boolean value) { identityVerified = value; }
  public boolean isAddressVerified() { return addressVerified; }
  public void setAddressVerified(boolean value) { addressVerified = value; }
  public boolean isEducationVerified() { return educationVerified; }
  public void setEducationVerified(boolean value) { educationVerified = value; }
  public boolean isBankDetailsCollected() { return bankDetailsCollected; }
  public void setBankDetailsCollected(boolean value) { bankDetailsCollected = value; }
  public boolean isPolicyAcknowledged() { return policyAcknowledged; }
  public void setPolicyAcknowledged(boolean value) { policyAcknowledged = value; }
  public boolean isOrientationCompleted() { return orientationCompleted; }
  public void setOrientationCompleted(boolean value) { orientationCompleted = value; }
  public boolean isEquipmentIssued() { return equipmentIssued; }
  public void setEquipmentIssued(boolean value) { equipmentIssued = value; }
  public String getNotes() { return notes; }
  public void setNotes(String value) { notes = value; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String value) { createdBy = value; }
  public String getUpdatedBy() { return updatedBy; }
  public void setUpdatedBy(String value) { updatedBy = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime value) { createdAt = value; }
  public LocalDateTime getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(LocalDateTime value) { updatedAt = value; }
}
