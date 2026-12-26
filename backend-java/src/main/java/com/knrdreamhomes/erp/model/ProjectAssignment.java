package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;

import java.time.LocalDateTime;

@Entity
@Table(name = "project_assignments")
@IdClass(ProjectAssignmentId.class)
public class ProjectAssignment {
  @Id
  @Column(name = "project_id")
  private String projectId;

  @Id
  @Column(name = "user_id")
  private String userId;

  @Column(name = "assigned_by")
  private String assignedBy;

  @Column(name = "assigned_at")
  private LocalDateTime assignedAt = LocalDateTime.now();

  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }
  public String getAssignedBy() { return assignedBy; }
  public void setAssignedBy(String assignedBy) { this.assignedBy = assignedBy; }
  public LocalDateTime getAssignedAt() { return assignedAt; }
  public void setAssignedAt(LocalDateTime assignedAt) { this.assignedAt = assignedAt; }
}
