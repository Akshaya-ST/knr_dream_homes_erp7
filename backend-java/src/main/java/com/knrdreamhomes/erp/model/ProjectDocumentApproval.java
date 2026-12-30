package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_document_approvals")
public class ProjectDocumentApproval {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "project_id", nullable = false, length = 80) private String projectId;
  @Column(name = "document_id", nullable = false) private Integer documentId;
  @Column(name = "version_number", nullable = false) private Integer versionNumber;
  @Column(nullable = false, length = 20) private String status = "PENDING";
  @Column(name = "submitted_by", nullable = false, length = 120) private String submittedBy;
  @Column(name = "submitted_at", nullable = false) private LocalDateTime submittedAt = LocalDateTime.now();
  @Column(name = "reviewed_by", length = 120) private String reviewedBy;
  @Column(name = "reviewed_at") private LocalDateTime reviewedAt;
  @Column(length = 2000) private String remarks;

  public Long getId(){return id;} public void setId(Long v){id=v;}
  public String getProjectId(){return projectId;} public void setProjectId(String v){projectId=v;}
  public Integer getDocumentId(){return documentId;} public void setDocumentId(Integer v){documentId=v;}
  public Integer getVersionNumber(){return versionNumber;} public void setVersionNumber(Integer v){versionNumber=v;}
  public String getStatus(){return status;} public void setStatus(String v){status=v;}
  public String getSubmittedBy(){return submittedBy;} public void setSubmittedBy(String v){submittedBy=v;}
  public LocalDateTime getSubmittedAt(){return submittedAt;} public void setSubmittedAt(LocalDateTime v){submittedAt=v;}
  public String getReviewedBy(){return reviewedBy;} public void setReviewedBy(String v){reviewedBy=v;}
  public LocalDateTime getReviewedAt(){return reviewedAt;} public void setReviewedAt(LocalDateTime v){reviewedAt=v;}
  public String getRemarks(){return remarks;} public void setRemarks(String v){remarks=v;}
}