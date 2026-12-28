package com.knrdreamhomes.erp.model;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "task_worklogs")
public class TaskWorklog {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "task_id", nullable = false)
  private Integer taskId;

  @Column(name = "project_id", nullable = false, length = 20)
  private String projectId;

  @Column(name = "user_id", nullable = false, length = 20)
  private String userId;

  @Column(name = "employee_name", nullable = false, length = 120)
  private String employeeName;

  @Column(name = "task_title", nullable = false, length = 200)
  private String taskTitle;

  @Column(name = "work_date", nullable = false)
  private LocalDate workDate;

  @Column(nullable = false, precision = 6, scale = 2)
  private BigDecimal hours;

  @Column(length = 1000)
  private String description;

  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer value) { this.id = value; }
  public Integer getTaskId() { return taskId; }
  public void setTaskId(Integer value) { this.taskId = value; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String value) { this.projectId = value; }
  public String getUserId() { return userId; }
  public void setUserId(String value) { this.userId = value; }
  public String getEmployeeName() { return employeeName; }
  public void setEmployeeName(String value) { this.employeeName = value; }
  public String getTaskTitle() { return taskTitle; }
  public void setTaskTitle(String value) { this.taskTitle = value; }
  public LocalDate getWorkDate() { return workDate; }
  public void setWorkDate(LocalDate value) { this.workDate = value; }
  public BigDecimal getHours() { return hours; }
  public void setHours(BigDecimal value) { this.hours = value; }
  public String getDescription() { return description; }
  public void setDescription(String value) { this.description = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime value) { this.createdAt = value; }
}
