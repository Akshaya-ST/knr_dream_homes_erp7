package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import com.fasterxml.jackson.annotation.JsonIgnore;
import java.time.LocalDateTime;

@Entity
@Table(name = "task_attachments")
public class TaskAttachment {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "task_id", nullable = false)
  private Integer taskId;

  @Column(name = "project_id", nullable = false, length = 20)
  private String projectId;

  @Column(name = "file_name", nullable = false, length = 255)
  private String fileName;

  @Column(name = "storage_key", nullable = false, length = 80)
  private String storageKey;

  @Column(name = "uploaded_by", nullable = false, length = 20)
  private String uploadedBy;

  @Column(name = "uploaded_by_name", nullable = false, length = 120)
  private String uploadedByName;

  @Column(name = "uploaded_at", nullable = false)
  private LocalDateTime uploadedAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public Integer getTaskId() { return taskId; }
  public void setTaskId(Integer taskId) { this.taskId = taskId; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getFileName() { return fileName; }
  public void setFileName(String fileName) { this.fileName = fileName; }
  @JsonIgnore
  public String getStorageKey() { return storageKey; }
  public void setStorageKey(String storageKey) { this.storageKey = storageKey; }
  public String getUploadedBy() { return uploadedBy; }
  public void setUploadedBy(String uploadedBy) { this.uploadedBy = uploadedBy; }
  public String getUploadedByName() { return uploadedByName; }
  public void setUploadedByName(String uploadedByName) { this.uploadedByName = uploadedByName; }
  public LocalDateTime getUploadedAt() { return uploadedAt; }
  public void setUploadedAt(LocalDateTime uploadedAt) { this.uploadedAt = uploadedAt; }
}
