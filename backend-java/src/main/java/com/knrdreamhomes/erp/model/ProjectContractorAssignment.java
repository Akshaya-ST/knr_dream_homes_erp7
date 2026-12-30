package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_contractor_assignments")
public class ProjectContractorAssignment {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "project_id", nullable = false, length = 40)
  private String projectId;
  @Column(name = "contractor_id", nullable = false)
  private Long contractorId;
  @Column(name = "work_scope", nullable = false, length = 500)
  private String workScope;
  @Column(name = "contract_reference", length = 100)
  private String contractReference;
  @Column(name = "agreed_amount", precision = 16, scale = 2)
  private BigDecimal agreedAmount = BigDecimal.ZERO;
  @Column(name = "start_date")
  private LocalDate startDate;
  @Column(name = "end_date")
  private LocalDate endDate;
  @Column(nullable = false, length = 20)
  private String status = "PLANNED";
  @Column(length = 500)
  private String notes;
  @Column(name = "assigned_by", length = 20)
  private String assignedBy;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Long getId(){return id;} public void setId(Long v){id=v;}
  public String getProjectId(){return projectId;} public void setProjectId(String v){projectId=v;}
  public Long getContractorId(){return contractorId;} public void setContractorId(Long v){contractorId=v;}
  public String getWorkScope(){return workScope;} public void setWorkScope(String v){workScope=v;}
  public String getContractReference(){return contractReference;} public void setContractReference(String v){contractReference=v;}
  public BigDecimal getAgreedAmount(){return agreedAmount;} public void setAgreedAmount(BigDecimal v){agreedAmount=v;}
  public LocalDate getStartDate(){return startDate;} public void setStartDate(LocalDate v){startDate=v;}
  public LocalDate getEndDate(){return endDate;} public void setEndDate(LocalDate v){endDate=v;}
  public String getStatus(){return status;} public void setStatus(String v){status=v;}
  public String getNotes(){return notes;} public void setNotes(String v){notes=v;}
  public String getAssignedBy(){return assignedBy;} public void setAssignedBy(String v){assignedBy=v;}
  public LocalDateTime getCreatedAt(){return createdAt;} public void setCreatedAt(LocalDateTime v){createdAt=v;}
}
