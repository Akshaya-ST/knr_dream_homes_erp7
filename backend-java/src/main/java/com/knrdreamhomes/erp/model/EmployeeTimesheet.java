package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "employee_timesheets",
    uniqueConstraints = @UniqueConstraint(name = "uq_timesheet_period",
        columnNames = {"project_id", "user_id", "period_start", "period_end"}))
public class EmployeeTimesheet {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "project_id", nullable = false, length = 20) private String projectId;
  @Column(name = "user_id", nullable = false, length = 20) private String userId;
  @Column(name = "employee_name", nullable = false, length = 120) private String employeeName;
  @Column(name = "period_start", nullable = false) private LocalDate periodStart;
  @Column(name = "period_end", nullable = false) private LocalDate periodEnd;
  @Column(nullable = false, length = 20) private String status = "SUBMITTED";
  @Column(name = "submitted_at", nullable = false) private LocalDateTime submittedAt = LocalDateTime.now();
  @Column(name = "reviewed_by", length = 20) private String reviewedBy;
  @Column(name = "reviewed_at") private LocalDateTime reviewedAt;
  @Column(length = 2000) private String remarks;
  @Column(name = "created_at", nullable = false) private LocalDateTime createdAt = LocalDateTime.now();
  @PreUpdate void touch() { }
  public Long getId(){return id;} public String getProjectId(){return projectId;} public void setProjectId(String v){projectId=v;}
  public String getUserId(){return userId;} public void setUserId(String v){userId=v;}
  public String getEmployeeName(){return employeeName;} public void setEmployeeName(String v){employeeName=v;}
  public LocalDate getPeriodStart(){return periodStart;} public void setPeriodStart(LocalDate v){periodStart=v;}
  public LocalDate getPeriodEnd(){return periodEnd;} public void setPeriodEnd(LocalDate v){periodEnd=v;}
  public String getStatus(){return status;} public void setStatus(String v){status=v;}
  public LocalDateTime getSubmittedAt(){return submittedAt;} public void setSubmittedAt(LocalDateTime v){submittedAt=v;}
  public String getReviewedBy(){return reviewedBy;} public void setReviewedBy(String v){reviewedBy=v;}
  public LocalDateTime getReviewedAt(){return reviewedAt;} public void setReviewedAt(LocalDateTime v){reviewedAt=v;}
  public String getRemarks(){return remarks;} public void setRemarks(String v){remarks=v;}
  public LocalDateTime getCreatedAt(){return createdAt;}
}