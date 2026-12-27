package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "leave_requests")
public class LeaveRequest {
  @Id
  private String id;

  @Column(name = "user_id", nullable = false)
  private String userId;

  @Column(name = "leave_type", nullable = false, length = 40)
  private String leaveType;

  @Column(name = "from_date", nullable = false)
  private LocalDate fromDate;

  @Column(name = "to_date", nullable = false)
  private LocalDate toDate;

  @Column(nullable = false, columnDefinition = "TEXT")
  private String reason;

  @Column(nullable = false, length = 20)
  private String status = "PENDING";

  @Column(name = "reviewer_id")
  private String reviewerId;

  @Column(name = "review_reason", columnDefinition = "TEXT")
  private String reviewReason;

  @Column(name = "applied_at", nullable = false)
  private LocalDateTime appliedAt = LocalDateTime.now();

  @Column(name = "reviewed_at")
  private LocalDateTime reviewedAt;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }
  public String getLeaveType() { return leaveType; }
  public void setLeaveType(String leaveType) { this.leaveType = leaveType; }
  public LocalDate getFromDate() { return fromDate; }
  public void setFromDate(LocalDate fromDate) { this.fromDate = fromDate; }
  public LocalDate getToDate() { return toDate; }
  public void setToDate(LocalDate toDate) { this.toDate = toDate; }
  public String getReason() { return reason; }
  public void setReason(String reason) { this.reason = reason; }
  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }
  public String getReviewerId() { return reviewerId; }
  public void setReviewerId(String reviewerId) { this.reviewerId = reviewerId; }
  public String getReviewReason() { return reviewReason; }
  public void setReviewReason(String reviewReason) { this.reviewReason = reviewReason; }
  public LocalDateTime getAppliedAt() { return appliedAt; }
  public void setAppliedAt(LocalDateTime appliedAt) { this.appliedAt = appliedAt; }
  public LocalDateTime getReviewedAt() { return reviewedAt; }
  public void setReviewedAt(LocalDateTime reviewedAt) { this.reviewedAt = reviewedAt; }
}
