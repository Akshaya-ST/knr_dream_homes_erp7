package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "cube_test_reports")
public class CubeTestReport {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  @Column(name = "stage_number")
  private Integer stageNumber;

  @Column(name = "mix_grade")
  private String mixGrade;

  @Column(name = "slump_mm", precision = 6, scale = 2)
  private BigDecimal slumpMm;

  @Column(name = "strength_7_day", precision = 6, scale = 2)
  private BigDecimal strength7Day;

  @Column(name = "strength_28_day", precision = 6, scale = 2)
  private BigDecimal strength28Day;

  @Column(name = "test_date")
  private LocalDate testDate = LocalDate.now();

  @Column(name = "tested_by")
  private String testedBy;

  private String remarks;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public Integer getStageNumber() { return stageNumber; }
  public void setStageNumber(Integer stageNumber) { this.stageNumber = stageNumber; }
  public String getMixGrade() { return mixGrade; }
  public void setMixGrade(String mixGrade) { this.mixGrade = mixGrade; }
  public BigDecimal getSlumpMm() { return slumpMm; }
  public void setSlumpMm(BigDecimal slumpMm) { this.slumpMm = slumpMm; }
  public BigDecimal getStrength7Day() { return strength7Day; }
  public void setStrength7Day(BigDecimal strength7Day) { this.strength7Day = strength7Day; }
  public BigDecimal getStrength28Day() { return strength28Day; }
  public void setStrength28Day(BigDecimal strength28Day) { this.strength28Day = strength28Day; }
  public LocalDate getTestDate() { return testDate; }
  public void setTestDate(LocalDate testDate) { this.testDate = testDate; }
  public String getTestedBy() { return testedBy; }
  public void setTestedBy(String testedBy) { this.testedBy = testedBy; }
  public String getRemarks() { return remarks; }
  public void setRemarks(String remarks) { this.remarks = remarks; }
}
