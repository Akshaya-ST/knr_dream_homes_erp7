package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_documents")
public class ProjectDocument {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;
  @Column(name = "project_id") private String projectId;
  @Column(nullable = false) private String category;
  @Column(name = "file_name", nullable = false) private String fileName;
  @Column(name = "file_url") private String fileUrl;
  @Column(name = "stage_tag") private String stageTag;
  @Column(name = "uploaded_by") private String uploadedBy;
  @Column(name = "uploaded_at") private LocalDateTime uploadedAt = LocalDateTime.now();
  @Column(name = "document_group_id", length = 64) private String documentGroupId;
  @Column(name = "version_number", nullable = false) private Integer versionNumber = 1;
  @Column(name = "current_version", nullable = false) private Boolean currentVersion = true;

  public Integer getId(){return id;} public void setId(Integer v){id=v;}
  public String getProjectId(){return projectId;} public void setProjectId(String v){projectId=v;}
  public String getCategory(){return category;} public void setCategory(String v){category=v;}
  public String getFileName(){return fileName;} public void setFileName(String v){fileName=v;}
  public String getFileUrl(){return fileUrl;} public void setFileUrl(String v){fileUrl=v;}
  public String getStageTag(){return stageTag;} public void setStageTag(String v){stageTag=v;}
  public String getUploadedBy(){return uploadedBy;} public void setUploadedBy(String v){uploadedBy=v;}
  public LocalDateTime getUploadedAt(){return uploadedAt;} public void setUploadedAt(LocalDateTime v){uploadedAt=v;}
  public String getDocumentGroupId(){return documentGroupId;} public void setDocumentGroupId(String v){documentGroupId=v;}
  public Integer getVersionNumber(){return versionNumber;} public void setVersionNumber(Integer v){versionNumber=v;}
  public Boolean getCurrentVersion(){return currentVersion;} public void setCurrentVersion(Boolean v){currentVersion=v;}
}
