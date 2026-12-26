package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "safety_incidents")
public class SafetyIncident {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number")
  private Integer stageNumber;

  private String severity;
  private String description;

  @Column(name = "corrective_action")
  private String correctiveAction;

  @Column(name = "incident_date")
  private LocalDate incidentDate = LocalDate.now();

  @Column(name = "reported_by")
  private String reportedBy;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public Integer getStageNumber() { return stageNumber; }
  public void setStageNumber(Integer stageNumber) { this.stageNumber = stageNumber; }
  public String getSeverity() { return severity; }
  public void setSeverity(String severity) { this.severity = severity; }
  public String getDescription() { return description; }
  public void setDescription(String description) { this.description = description; }
  public String getCorrectiveAction() { return correctiveAction; }
  public void setCorrectiveAction(String correctiveAction) { this.correctiveAction = correctiveAction; }
  public LocalDate getIncidentDate() { return incidentDate; }
  public void setIncidentDate(LocalDate incidentDate) { this.incidentDate = incidentDate; }
  public String getReportedBy() { return reportedBy; }
  public void setReportedBy(String reportedBy) { this.reportedBy = reportedBy; }
}
