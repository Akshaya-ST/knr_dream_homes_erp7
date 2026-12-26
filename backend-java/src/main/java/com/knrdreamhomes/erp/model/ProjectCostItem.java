package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "project_cost_items")
public class ProjectCostItem {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id")
  private String projectId;

  @Column(nullable = false)
  private String category;

  @Column(name = "estimated_cost")
  private long estimatedCost;

  @Column(name = "actual_cost")
  private long actualCost;

  private String remarks;

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getCategory() { return category; }
  public void setCategory(String category) { this.category = category; }
  public long getEstimatedCost() { return estimatedCost; }
  public void setEstimatedCost(long estimatedCost) { this.estimatedCost = estimatedCost; }
  public long getActualCost() { return actualCost; }
  public void setActualCost(long actualCost) { this.actualCost = actualCost; }
  public String getRemarks() { return remarks; }
  public void setRemarks(String remarks) { this.remarks = remarks; }
}
