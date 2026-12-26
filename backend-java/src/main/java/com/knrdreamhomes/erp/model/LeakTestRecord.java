package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "leak_test_records")
public class LeakTestRecord {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number")
  private Integer stageNumber;

  private String area;
  private String method;
  private boolean passed;

  @Column(name = "tested_by")
  private String testedBy;

  @Column(name = "test_date")
  private LocalDate testDate = LocalDate.now();

  private String remarks;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public Integer getStageNumber() { return stageNumber; }
  public void setStageNumber(Integer stageNumber) { this.stageNumber = stageNumber; }
  public String getArea() { return area; }
  public void setArea(String area) { this.area = area; }
  public String getMethod() { return method; }
  public void setMethod(String method) { this.method = method; }
  public boolean isPassed() { return passed; }
  public void setPassed(boolean passed) { this.passed = passed; }
  public String getTestedBy() { return testedBy; }
  public void setTestedBy(String testedBy) { this.testedBy = testedBy; }
  public LocalDate getTestDate() { return testDate; }
  public void setTestDate(LocalDate testDate) { this.testDate = testDate; }
  public String getRemarks() { return remarks; }
  public void setRemarks(String remarks) { this.remarks = remarks; }
}
