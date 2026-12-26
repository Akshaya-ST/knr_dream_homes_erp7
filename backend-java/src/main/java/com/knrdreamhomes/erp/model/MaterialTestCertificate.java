package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "material_test_certificates")
public class MaterialTestCertificate {
  @Id
  private String id;

  @Column(name = "project_id")
  private String projectId;

  private String material;

  @Column(name = "batch_no")
  private String batchNo;

  @Column(name = "certificate_no")
  private String certificateNo;

  private String supplier;

  @Column(name = "test_result")
  private String testResult;

  @Column(name = "cert_date")
  private LocalDate certDate = LocalDate.now();

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getMaterial() { return material; }
  public void setMaterial(String material) { this.material = material; }
  public String getBatchNo() { return batchNo; }
  public void setBatchNo(String batchNo) { this.batchNo = batchNo; }
  public String getCertificateNo() { return certificateNo; }
  public void setCertificateNo(String certificateNo) { this.certificateNo = certificateNo; }
  public String getSupplier() { return supplier; }
  public void setSupplier(String supplier) { this.supplier = supplier; }
  public String getTestResult() { return testResult; }
  public void setTestResult(String testResult) { this.testResult = testResult; }
  public LocalDate getCertDate() { return certDate; }
  public void setCertDate(LocalDate certDate) { this.certDate = certDate; }
}
