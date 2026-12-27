package com.knrdreamhomes.erp.model;

import java.time.LocalDateTime;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "task_progress_updates")
public class TaskProgressUpdate {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;
  @Column(name = "task_id", nullable = false)
  private Integer taskId;
  @Column(name = "author_id", nullable = false)
  private String authorId;
  @Column(name = "progress_percent", nullable = false)
  private int progressPercent;
  @Column(length = 500)
  private String note;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer value) { this.id = value; }
  public Integer getTaskId() { return taskId; }
  public void setTaskId(Integer value) { this.taskId = value; }
  public String getAuthorId() { return authorId; }
  public void setAuthorId(String value) { this.authorId = value; }
  public int getProgressPercent() { return progressPercent; }
  public void setProgressPercent(int value) { this.progressPercent = value; }
  public String getNote() { return note; }
  public void setNote(String value) { this.note = value; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime value) { this.createdAt = value; }
}
