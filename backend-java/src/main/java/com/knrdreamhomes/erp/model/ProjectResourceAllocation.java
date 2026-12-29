package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_resource_allocations")
public class ProjectResourceAllocation {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "project_id", nullable = false) private String projectId;
  @Column(name = "user_id", nullable = false) private String userId;
  @Column(name = "allocation_percent", nullable = false) private int allocationPercent;
  @Column(name = "start_date", nullable = false) private LocalDate startDate;
  @Column(name = "end_date", nullable = false) private LocalDate endDate;
  @Column(length = 500) private String notes;
  @Column(name = "created_by", nullable = false) private String createdBy;
  @Column(name = "created_at", nullable = false) private LocalDateTime createdAt = LocalDateTime.now();
  @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt = LocalDateTime.now();

  public Long getId() { return id; }
  public void setId(Long id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }
  public int getAllocationPercent() { return allocationPercent; }
  public void setAllocationPercent(int allocationPercent) { this.allocationPercent = allocationPercent; }
  public LocalDate getStartDate() { return startDate; }
  public void setStartDate(LocalDate startDate) { this.startDate = startDate; }
  public LocalDate getEndDate() { return endDate; }
  public void setEndDate(LocalDate endDate) { this.endDate = endDate; }
  public String getNotes() { return notes; }
  public void setNotes(String notes) { this.notes = notes; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String createdBy) { this.createdBy = createdBy; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
  public LocalDateTime getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(LocalDateTime updatedAt) { this.updatedAt = updatedAt; }
}
