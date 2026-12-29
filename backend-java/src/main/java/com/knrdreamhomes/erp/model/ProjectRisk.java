package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_risks")
public class ProjectRisk {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "project_id", nullable = false) private String projectId;
  @Column(nullable = false, length = 160) private String title;
  @Column(length = 2000) private String description;
  @Column(nullable = false, length = 80) private String category;
  @Column(nullable = false) private int likelihood;
  @Column(nullable = false) private int impact;
  @Column(name = "mitigation_plan", length = 2000) private String mitigationPlan;
  @Column(name = "owner_id") private String ownerId;
  @Column(name = "target_date") private LocalDate targetDate;
  @Column(nullable = false, length = 20) private String status = "OPEN";
  @Column(name = "created_by", nullable = false) private String createdBy;
  @Column(name = "created_at", nullable = false) private LocalDateTime createdAt = LocalDateTime.now();
  @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt = LocalDateTime.now();

  @Transient
  public int getRiskScore() { return likelihood * impact; }

  public Long getId() { return id; }
  public void setId(Long id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getTitle() { return title; }
  public void setTitle(String title) { this.title = title; }
  public String getDescription() { return description; }
  public void setDescription(String description) { this.description = description; }
  public String getCategory() { return category; }
  public void setCategory(String category) { this.category = category; }
  public int getLikelihood() { return likelihood; }
  public void setLikelihood(int likelihood) { this.likelihood = likelihood; }
  public int getImpact() { return impact; }
  public void setImpact(int impact) { this.impact = impact; }
  public String getMitigationPlan() { return mitigationPlan; }
  public void setMitigationPlan(String mitigationPlan) { this.mitigationPlan = mitigationPlan; }
  public String getOwnerId() { return ownerId; }
  public void setOwnerId(String ownerId) { this.ownerId = ownerId; }
  public LocalDate getTargetDate() { return targetDate; }
  public void setTargetDate(LocalDate targetDate) { this.targetDate = targetDate; }
  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String createdBy) { this.createdBy = createdBy; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
  public LocalDateTime getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(LocalDateTime updatedAt) { this.updatedAt = updatedAt; }
}
