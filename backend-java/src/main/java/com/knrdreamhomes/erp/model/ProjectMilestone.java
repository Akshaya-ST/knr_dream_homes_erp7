package com.knrdreamhomes.erp.model;

import java.time.LocalDate;
import java.time.LocalDateTime;
import jakarta.persistence.*;

@Entity
@Table(name="project_milestones")
public class ProjectMilestone {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
  @Column(name="project_id",nullable=false,length=20) private String projectId;
  @Column(nullable=false,length=160) private String title;
  @Column(length=1000) private String description;
  @Column(name="target_date") private LocalDate targetDate;
  @Column(name="completed_date") private LocalDate completedDate;
  @Column(nullable=false) private Integer progress=0;
  @Column(nullable=false,length=20) private String status="OPEN";
  @Column(name="created_by",nullable=false,length=20) private String createdBy;
  @Column(name="created_at",nullable=false) private LocalDateTime createdAt=LocalDateTime.now();
  @Column(name="updated_at",nullable=false) private LocalDateTime updatedAt=LocalDateTime.now();
  @PreUpdate void touch(){updatedAt=LocalDateTime.now();}
  public Long getId(){return id;} public String getProjectId(){return projectId;} public void setProjectId(String v){projectId=v;}
  public String getTitle(){return title;} public void setTitle(String v){title=v;}
  public String getDescription(){return description;} public void setDescription(String v){description=v;}
  public LocalDate getTargetDate(){return targetDate;} public void setTargetDate(LocalDate v){targetDate=v;}
  public LocalDate getCompletedDate(){return completedDate;} public void setCompletedDate(LocalDate v){completedDate=v;}
  public Integer getProgress(){return progress;} public void setProgress(Integer v){progress=v;}
  public String getStatus(){return status;} public void setStatus(String v){status=v;}
  public String getCreatedBy(){return createdBy;} public void setCreatedBy(String v){createdBy=v;}
  public LocalDateTime getCreatedAt(){return createdAt;} public LocalDateTime getUpdatedAt(){return updatedAt;}
}