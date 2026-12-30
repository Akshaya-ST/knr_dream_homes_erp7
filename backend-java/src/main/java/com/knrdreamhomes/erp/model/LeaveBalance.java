package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "leave_balances", uniqueConstraints = @UniqueConstraint(
    name = "uq_leave_balance_employee_year_type",
    columnNames = {"user_id", "leave_year", "leave_type"}))
public class LeaveBalance {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "user_id", nullable = false, length = 20)
  private String userId;
  @Column(name = "leave_year", nullable = false)
  private int leaveYear;
  @Column(name = "leave_type", nullable = false, length = 40)
  private String leaveType;
  @Column(name = "entitled_days", nullable = false)
  private int entitledDays;
  @Column(name = "used_days", nullable = false)
  private int usedDays;
  @Column(name = "updated_by", nullable = false, length = 20)
  private String updatedBy;
  @Column(name = "updated_at", nullable = false)
  private LocalDateTime updatedAt = LocalDateTime.now();

  public Long getId() { return id; }
  public void setId(Long value) { id = value; }
  public String getUserId() { return userId; }
  public void setUserId(String value) { userId = value; }
  public int getLeaveYear() { return leaveYear; }
  public void setLeaveYear(int value) { leaveYear = value; }
  public String getLeaveType() { return leaveType; }
  public void setLeaveType(String value) { leaveType = value; }
  public int getEntitledDays() { return entitledDays; }
  public void setEntitledDays(int value) { entitledDays = value; }
  public int getUsedDays() { return usedDays; }
  public void setUsedDays(int value) { usedDays = value; }
  public String getUpdatedBy() { return updatedBy; }
  public void setUpdatedBy(String value) { updatedBy = value; }
  public LocalDateTime getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(LocalDateTime value) { updatedAt = value; }
  public int getRemainingDays() { return entitledDays - usedDays; }
}
