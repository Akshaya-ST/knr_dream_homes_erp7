package com.knrdreamhomes.erp.model;

import java.time.LocalDateTime;
import jakarta.persistence.*;

@Entity
@Table(name="task_dependencies", uniqueConstraints=@UniqueConstraint(name="uq_task_dependency_pair", columnNames={"task_id","depends_on_task_id"}))
public class TaskDependency {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
  @Column(name="task_id", nullable=false) private Integer taskId;
  @Column(name="depends_on_task_id", nullable=false) private Integer dependsOnTaskId;
  @Column(name="created_by", nullable=false, length=20) private String createdBy;
  @Column(name="created_at", nullable=false) private LocalDateTime createdAt=LocalDateTime.now();
  public Long getId(){return id;} public Integer getTaskId(){return taskId;} public void setTaskId(Integer v){taskId=v;}
  public Integer getDependsOnTaskId(){return dependsOnTaskId;} public void setDependsOnTaskId(Integer v){dependsOnTaskId=v;}
  public String getCreatedBy(){return createdBy;} public void setCreatedBy(String v){createdBy=v;}
  public LocalDateTime getCreatedAt(){return createdAt;}
}