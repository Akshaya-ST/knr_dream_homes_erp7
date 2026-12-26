package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDateTime;

@Entity
@Table(name = "notifications")
public class Notification {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "user_role")
  private String userRole;

  @Column(name = "user_id")
  private String userId;

  private String title;
  private String body;

  @Column(name = "time_label")
  private String timeLabel;

  private String kind;
  private String priority = "normal";

  @Column(name = "is_read")
  private boolean read;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getUserRole() { return userRole; }
  public void setUserRole(String userRole) { this.userRole = userRole; }
  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }
  public String getTitle() { return title; }
  public void setTitle(String title) { this.title = title; }
  public String getBody() { return body; }
  public void setBody(String body) { this.body = body; }
  public String getTimeLabel() { return timeLabel; }
  public void setTimeLabel(String timeLabel) { this.timeLabel = timeLabel; }
  public String getKind() { return kind; }
  public void setKind(String kind) { this.kind = kind; }
  public String getPriority() { return priority; }
  public void setPriority(String priority) { this.priority = priority; }
  public boolean isRead() { return read; }
  public void setRead(boolean read) { this.read = read; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
