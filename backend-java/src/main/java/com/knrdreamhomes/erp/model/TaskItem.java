package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "tasks")
public class TaskItem {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  private String title;
  private String project;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "start_date")
  private LocalDate startDate;

  @Column(name = "due_date")
  private LocalDate dueDate;

  @Column(name = "assigned_to")
  private String assignedTo;

  @Column(name = "created_by")
  private String createdBy;

  private boolean done;

  @Column(name = "progress_percent", nullable = false)
  private int progressPercent = 0;

  @Column(name = "progress_updated_at")
  private LocalDateTime progressUpdatedAt;

  @Column(name = "approval_status")
  private String approvalStatus = "NOT_SUBMITTED";
  @Column(name = "submitted_at")
  private LocalDateTime submittedAt;
  @Column(name = "reviewed_by")
  private String reviewedBy;
  @Column(name = "reviewed_at")
  private LocalDateTime reviewedAt;
  @Column(name = "review_remarks", length = 2000)
  private String reviewRemarks;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getTitle() { return title; }
  public void setTitle(String title) { this.title = title; }
  public String getProject() { return project; }
  public void setProject(String project) { this.project = project; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public LocalDate getStartDate() { return startDate; }
  public void setStartDate(LocalDate startDate) { this.startDate = startDate; }
  public LocalDate getDueDate() { return dueDate; }
  public void setDueDate(LocalDate dueDate) { this.dueDate = dueDate; }
  public String getAssignedTo() { return assignedTo; }
  public void setAssignedTo(String assignedTo) { this.assignedTo = assignedTo; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String createdBy) { this.createdBy = createdBy; }
  public boolean isDone() { return done; }
  public void setDone(boolean done) { this.done = done; }
  public int getProgressPercent() { return progressPercent; }
  public void setProgressPercent(int value) { this.progressPercent = value; }
  public LocalDateTime getProgressUpdatedAt() { return progressUpdatedAt; }
  public void setProgressUpdatedAt(LocalDateTime value) { this.progressUpdatedAt = value; }
  public String getApprovalStatus() { return approvalStatus; }
  public void setApprovalStatus(String value) { this.approvalStatus = value; }
  public LocalDateTime getSubmittedAt() { return submittedAt; }
  public void setSubmittedAt(LocalDateTime value) { this.submittedAt = value; }
  public String getReviewedBy() { return reviewedBy; }
  public void setReviewedBy(String value) { this.reviewedBy = value; }
  public LocalDateTime getReviewedAt() { return reviewedAt; }
  public void setReviewedAt(LocalDateTime value) { this.reviewedAt = value; }
  public String getReviewRemarks() { return reviewRemarks; }
  public void setReviewRemarks(String value) { this.reviewRemarks = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
