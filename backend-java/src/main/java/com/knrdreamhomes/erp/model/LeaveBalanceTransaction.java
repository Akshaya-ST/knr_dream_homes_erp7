package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "leave_balance_transactions")
public class LeaveBalanceTransaction {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "user_id", nullable = false, length = 20)
  private String userId;
  @Column(name = "leave_request_id", nullable = false, unique = true, length = 40)
  private String leaveRequestId;
  @Column(name = "leave_year", nullable = false)
  private int leaveYear;
  @Column(name = "leave_type", nullable = false, length = 40)
  private String leaveType;
  @Column(name = "days_changed", nullable = false)
  private int daysChanged;
  @Column(name = "balance_after", nullable = false)
  private int balanceAfter;
  @Column(name = "description", nullable = false, length = 500)
  private String description;
  @Column(name = "created_by", nullable = false, length = 20)
  private String createdBy;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Long getId() { return id; }
  public void setId(Long value) { id = value; }
  public String getUserId() { return userId; }
  public void setUserId(String value) { userId = value; }
  public String getLeaveRequestId() { return leaveRequestId; }
  public void setLeaveRequestId(String value) { leaveRequestId = value; }
  public int getLeaveYear() { return leaveYear; }
  public void setLeaveYear(int value) { leaveYear = value; }
  public String getLeaveType() { return leaveType; }
  public void setLeaveType(String value) { leaveType = value; }
  public int getDaysChanged() { return daysChanged; }
  public void setDaysChanged(int value) { daysChanged = value; }
  public int getBalanceAfter() { return balanceAfter; }
  public void setBalanceAfter(int value) { balanceAfter = value; }
  public String getDescription() { return description; }
  public void setDescription(String value) { description = value; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String value) { createdBy = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime value) { createdAt = value; }
}
