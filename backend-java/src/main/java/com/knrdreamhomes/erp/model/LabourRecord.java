package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "labour_records")
public class LabourRecord {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number")
  private Integer stageNumber;

  private String trade;

  @Column(name = "worker_count")
  private Integer workerCount;

  private String contractor;

  @Column(name = "work_date")
  private LocalDate workDate = LocalDate.now();

  @Column(precision = 5, scale = 2)
  private BigDecimal hours = BigDecimal.valueOf(8);

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public Integer getStageNumber() { return stageNumber; }
  public void setStageNumber(Integer stageNumber) { this.stageNumber = stageNumber; }
  public String getTrade() { return trade; }
  public void setTrade(String trade) { this.trade = trade; }
  public Integer getWorkerCount() { return workerCount; }
  public void setWorkerCount(Integer workerCount) { this.workerCount = workerCount; }
  public String getContractor() { return contractor; }
  public void setContractor(String contractor) { this.contractor = contractor; }
  public LocalDate getWorkDate() { return workDate; }
  public void setWorkDate(LocalDate workDate) { this.workDate = workDate; }
  public BigDecimal getHours() { return hours; }
  public void setHours(BigDecimal hours) { this.hours = hours; }
}
