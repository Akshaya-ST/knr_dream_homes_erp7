package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "attendance_regularization_requests")
public class AttendanceRegularizationRequest {
  @Id
  private String id;
  @Column(name = "user_id", nullable = false, length = 20)
  private String userId;
  @Column(name = "attendance_date", nullable = false)
  private LocalDate attendanceDate;
  @Column(name = "requested_check_in")
  private LocalDateTime requestedCheckIn;
  @Column(name = "requested_check_out")
  private LocalDateTime requestedCheckOut;
  @Column(nullable = false, columnDefinition = "TEXT")
  private String reason;
  @Column(nullable = false, length = 20)
  private String status = "PENDING";
  @Column(name = "reviewer_id", length = 20)
  private String reviewerId;
  @Column(name = "reviewer_remarks", columnDefinition = "TEXT")
  private String reviewerRemarks;
  @Column(name = "reviewed_at")
  private LocalDateTime reviewedAt;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();
  @Column(name = "updated_at", nullable = false)
  private LocalDateTime updatedAt = LocalDateTime.now();

  public String getId() { return id; }
  public void setId(String value) { id = value; }
  public String getUserId() { return userId; }
  public void setUserId(String value) { userId = value; }
  public LocalDate getAttendanceDate() { return attendanceDate; }
  public void setAttendanceDate(LocalDate value) { attendanceDate = value; }
  public LocalDateTime getRequestedCheckIn() { return requestedCheckIn; }
  public void setRequestedCheckIn(LocalDateTime value) { requestedCheckIn = value; }
  public LocalDateTime getRequestedCheckOut() { return requestedCheckOut; }
  public void setRequestedCheckOut(LocalDateTime value) { requestedCheckOut = value; }
  public String getReason() { return reason; }
  public void setReason(String value) { reason = value; }
  public String getStatus() { return status; }
  public void setStatus(String value) { status = value; }
  public String getReviewerId() { return reviewerId; }
  public void setReviewerId(String value) { reviewerId = value; }
  public String getReviewerRemarks() { return reviewerRemarks; }
  public void setReviewerRemarks(String value) { reviewerRemarks = value; }
  public LocalDateTime getReviewedAt() { return reviewedAt; }
  public void setReviewedAt(LocalDateTime value) { reviewedAt = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime value) { createdAt = value; }
  public LocalDateTime getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(LocalDateTime value) { updatedAt = value; }
}
