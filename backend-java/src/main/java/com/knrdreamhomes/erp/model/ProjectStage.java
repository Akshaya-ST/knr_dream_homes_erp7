package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "project_stages")
public class ProjectStage {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number", nullable = false)
  private int stageNumber;

  @Column(name = "activity_id", nullable = false)
  private String activityId;

  @Column(nullable = false)
  private String name;

  @Column(name = "wbs_group", nullable = false)
  private String wbsGroup;

  @Column(name = "assigned_to")
  private String assignedTo;

  private String department;

  @Column(name = "planned_start")
  private LocalDate plannedStart;

  @Column(name = "planned_finish")
  private LocalDate plannedFinish;

  @Column(name = "actual_start")
  private LocalDate actualStart;

  @Column(name = "actual_finish")
  private LocalDate actualFinish;

  @Column(name = "planned_qty", precision = 10, scale = 2)
  private BigDecimal plannedQty = BigDecimal.ZERO;

  @Column(name = "completed_qty", precision = 10, scale = 2)
  private BigDecimal completedQty = BigDecimal.ZERO;

  private int progress;

  @Column(name = "material_requirement")
  private String materialRequirement;

  @Column(name = "labour_requirement")
  private String labourRequirement;

  @Column(name = "estimated_cost")
  private long estimatedCost;

  @Column(name = "actual_cost")
  private long actualCost;

  @Column(name = "inspection_status")
  private String inspectionStatus = "pending";

  @Column(name = "approval_status")
  private String approvalStatus = "pending";

  private String remarks;

  @Column(name = "inspection_remarks")
  private String inspectionRemarks;

  @JdbcTypeCode(SqlTypes.ARRAY)
  @Column(columnDefinition = "text[]")
  private String[] photos = new String[0];

  @JdbcTypeCode(SqlTypes.ARRAY)
  @Column(columnDefinition = "text[]")
  private String[] documents = new String[0];

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public int getStageNumber() { return stageNumber; }
  public void setStageNumber(int stageNumber) { this.stageNumber = stageNumber; }
  public String getActivityId() { return activityId; }
  public void setActivityId(String activityId) { this.activityId = activityId; }
  public String getName() { return name; }
  public void setName(String name) { this.name = name; }
  public String getWbsGroup() { return wbsGroup; }
  public void setWbsGroup(String wbsGroup) { this.wbsGroup = wbsGroup; }
  public String getAssignedTo() { return assignedTo; }
  public void setAssignedTo(String assignedTo) { this.assignedTo = assignedTo; }
  public String getDepartment() { return department; }
  public void setDepartment(String department) { this.department = department; }
  public LocalDate getPlannedStart() { return plannedStart; }
  public void setPlannedStart(LocalDate plannedStart) { this.plannedStart = plannedStart; }
  public LocalDate getPlannedFinish() { return plannedFinish; }
  public void setPlannedFinish(LocalDate plannedFinish) { this.plannedFinish = plannedFinish; }
  public LocalDate getActualStart() { return actualStart; }
  public void setActualStart(LocalDate actualStart) { this.actualStart = actualStart; }
  public LocalDate getActualFinish() { return actualFinish; }
  public void setActualFinish(LocalDate actualFinish) { this.actualFinish = actualFinish; }
  public BigDecimal getPlannedQty() { return plannedQty; }
  public void setPlannedQty(BigDecimal plannedQty) { this.plannedQty = plannedQty; }
  public BigDecimal getCompletedQty() { return completedQty; }
  public void setCompletedQty(BigDecimal completedQty) { this.completedQty = completedQty; }
  public int getProgress() { return progress; }
  public void setProgress(int progress) { this.progress = progress; }
  public String getMaterialRequirement() { return materialRequirement; }
  public void setMaterialRequirement(String materialRequirement) { this.materialRequirement = materialRequirement; }
  public String getLabourRequirement() { return labourRequirement; }
  public void setLabourRequirement(String labourRequirement) { this.labourRequirement = labourRequirement; }
  public long getEstimatedCost() { return estimatedCost; }
  public void setEstimatedCost(long estimatedCost) { this.estimatedCost = estimatedCost; }
  public long getActualCost() { return actualCost; }
  public void setActualCost(long actualCost) { this.actualCost = actualCost; }
  public String getInspectionStatus() { return inspectionStatus; }
  public void setInspectionStatus(String inspectionStatus) { this.inspectionStatus = inspectionStatus; }
  public String getApprovalStatus() { return approvalStatus; }
  public void setApprovalStatus(String approvalStatus) { this.approvalStatus = approvalStatus; }
  public String getRemarks() { return remarks; }
  public void setRemarks(String remarks) { this.remarks = remarks; }
  public String getInspectionRemarks() { return inspectionRemarks; }
  public void setInspectionRemarks(String inspectionRemarks) { this.inspectionRemarks = inspectionRemarks; }
  public String[] getPhotos() { return photos; }
  public void setPhotos(String[] photos) { this.photos = photos; }
  public String[] getDocuments() { return documents; }
  public void setDocuments(String[] documents) { this.documents = documents; }
}
