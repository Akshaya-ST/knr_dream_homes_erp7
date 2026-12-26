package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "variation_costs")
public class VariationCost {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  private String description;
  private long amount;

  @Column(name = "variation_date")
  private LocalDate variationDate = LocalDate.now();

  private boolean approved;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getDescription() { return description; }
  public void setDescription(String description) { this.description = description; }
  public long getAmount() { return amount; }
  public void setAmount(long amount) { this.amount = amount; }
  public LocalDate getVariationDate() { return variationDate; }
  public void setVariationDate(LocalDate variationDate) { this.variationDate = variationDate; }
  public boolean isApproved() { return approved; }
  public void setApproved(boolean approved) { this.approved = approved; }
}
