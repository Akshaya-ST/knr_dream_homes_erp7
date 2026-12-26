package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "snag_items")
public class SnagItem {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number")
  private Integer stageNumber;

  private String location;
  private String description;
  private String severity;
  private String status = "open";

  @Column(name = "rectification_photo")
  private String rectificationPhoto;

  @Column(name = "closed_by")
  private String closedBy;

  @Column(name = "closed_on")
  private LocalDate closedOn;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public Integer getStageNumber() { return stageNumber; }
  public void setStageNumber(Integer stageNumber) { this.stageNumber = stageNumber; }
  public String getLocation() { return location; }
  public void setLocation(String location) { this.location = location; }
  public String getDescription() { return description; }
  public void setDescription(String description) { this.description = description; }
  public String getSeverity() { return severity; }
  public void setSeverity(String severity) { this.severity = severity; }
  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }
  public String getRectificationPhoto() { return rectificationPhoto; }
  public void setRectificationPhoto(String rectificationPhoto) { this.rectificationPhoto = rectificationPhoto; }
  public String getClosedBy() { return closedBy; }
  public void setClosedBy(String closedBy) { this.closedBy = closedBy; }
  public LocalDate getClosedOn() { return closedOn; }
  public void setClosedOn(LocalDate closedOn) { this.closedOn = closedOn; }
}
