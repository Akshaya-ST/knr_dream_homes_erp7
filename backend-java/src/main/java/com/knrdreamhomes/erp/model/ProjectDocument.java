package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDateTime;

@Entity
@Table(name = "project_documents")
public class ProjectDocument {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id")
  private String projectId;

  @Column(nullable = false)
  private String category;

  @Column(name = "file_name", nullable = false)
  private String fileName;

  @Column(name = "file_url")
  private String fileUrl;

  @Column(name = "stage_tag")
  private String stageTag;

  @Column(name = "uploaded_by")
  private String uploadedBy;

  @Column(name = "uploaded_at")
  private LocalDateTime uploadedAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getCategory() { return category; }
  public void setCategory(String category) { this.category = category; }
  public String getFileName() { return fileName; }
  public void setFileName(String fileName) { this.fileName = fileName; }
  public String getFileUrl() { return fileUrl; }
  public void setFileUrl(String fileUrl) { this.fileUrl = fileUrl; }
  public String getStageTag() { return stageTag; }
  public void setStageTag(String stageTag) { this.stageTag = stageTag; }
  public String getUploadedBy() { return uploadedBy; }
  public void setUploadedBy(String uploadedBy) { this.uploadedBy = uploadedBy; }
  public LocalDateTime getUploadedAt() { return uploadedAt; }
  public void setUploadedAt(LocalDateTime uploadedAt) { this.uploadedAt = uploadedAt; }
}
