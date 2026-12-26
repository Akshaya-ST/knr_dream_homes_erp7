package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "projects")
public class Project {
  @Id
  private String id;

  @Column(nullable = false)
  private String name;

  private String client;

  @Column(name = "client_mobile")
  private String clientMobile;

  @Column(name = "client_email")
  private String clientEmail;

  private String manager;

  @Column(name = "site_engineer")
  private String siteEngineer;

  private String architect;

  @Column(name = "structural_engineer")
  private String structuralEngineer;

  @Column(name = "project_type")
  private String projectType;

  @Column(name = "site_address")
  private String siteAddress;

  private String city;

  @Column(name = "land_area_sqft", precision = 10, scale = 2)
  private BigDecimal landAreaSqft = BigDecimal.ZERO;

  @Column(name = "built_up_area_sqft", precision = 10, scale = 2)
  private BigDecimal builtUpAreaSqft = BigDecimal.ZERO;

  private int floors;
  private int bedrooms;
  private int bathrooms;

  @Column(name = "contract_value")
  private long contractValue;

  @Column(name = "revised_contract_value")
  private long revisedContractValue;

  @Column(name = "permit_number")
  private String permitNumber;

  @Column(name = "agreement_number")
  private String agreementNumber;

  @Column(name = "soil_report_status")
  private String soilReportStatus;

  @Column(name = "start_date")
  private LocalDate startDate;

  @Column(name = "target_date")
  private LocalDate targetDate;

  @Column(name = "completed_on")
  private LocalDate completedOn;

  private String status = "PLANNING";

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getName() { return name; }
  public void setName(String name) { this.name = name; }
  public String getClient() { return client; }
  public void setClient(String client) { this.client = client; }
  public String getClientMobile() { return clientMobile; }
  public void setClientMobile(String clientMobile) { this.clientMobile = clientMobile; }
  public String getClientEmail() { return clientEmail; }
  public void setClientEmail(String clientEmail) { this.clientEmail = clientEmail; }
  public String getManager() { return manager; }
  public void setManager(String manager) { this.manager = manager; }
  public String getSiteEngineer() { return siteEngineer; }
  public void setSiteEngineer(String siteEngineer) { this.siteEngineer = siteEngineer; }
  public String getArchitect() { return architect; }
  public void setArchitect(String architect) { this.architect = architect; }
  public String getStructuralEngineer() { return structuralEngineer; }
  public void setStructuralEngineer(String structuralEngineer) { this.structuralEngineer = structuralEngineer; }
  public String getProjectType() { return projectType; }
  public void setProjectType(String projectType) { this.projectType = projectType; }
  public String getSiteAddress() { return siteAddress; }
  public void setSiteAddress(String siteAddress) { this.siteAddress = siteAddress; }
  public String getCity() { return city; }
  public void setCity(String city) { this.city = city; }
  public BigDecimal getLandAreaSqft() { return landAreaSqft; }
  public void setLandAreaSqft(BigDecimal landAreaSqft) { this.landAreaSqft = landAreaSqft; }
  public BigDecimal getBuiltUpAreaSqft() { return builtUpAreaSqft; }
  public void setBuiltUpAreaSqft(BigDecimal builtUpAreaSqft) { this.builtUpAreaSqft = builtUpAreaSqft; }
  public int getFloors() { return floors; }
  public void setFloors(int floors) { this.floors = floors; }
  public int getBedrooms() { return bedrooms; }
  public void setBedrooms(int bedrooms) { this.bedrooms = bedrooms; }
  public int getBathrooms() { return bathrooms; }
  public void setBathrooms(int bathrooms) { this.bathrooms = bathrooms; }
  public long getContractValue() { return contractValue; }
  public void setContractValue(long contractValue) { this.contractValue = contractValue; }
  public long getRevisedContractValue() { return revisedContractValue; }
  public void setRevisedContractValue(long revisedContractValue) { this.revisedContractValue = revisedContractValue; }
  public String getPermitNumber() { return permitNumber; }
  public void setPermitNumber(String permitNumber) { this.permitNumber = permitNumber; }
  public String getAgreementNumber() { return agreementNumber; }
  public void setAgreementNumber(String agreementNumber) { this.agreementNumber = agreementNumber; }
  public String getSoilReportStatus() { return soilReportStatus; }
  public void setSoilReportStatus(String soilReportStatus) { this.soilReportStatus = soilReportStatus; }
  public LocalDate getStartDate() { return startDate; }
  public void setStartDate(LocalDate startDate) { this.startDate = startDate; }
  public LocalDate getTargetDate() { return targetDate; }
  public void setTargetDate(LocalDate targetDate) { this.targetDate = targetDate; }
  public LocalDate getCompletedOn() { return completedOn; }
  public void setCompletedOn(LocalDate completedOn) { this.completedOn = completedOn; }
  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
