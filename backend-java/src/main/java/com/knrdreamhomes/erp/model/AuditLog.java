package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "audit_logs")
public class AuditLog {

  @Id
  private String id;

  @Column(name = "user_id")
  private String userId;

  @Column(name = "actor_name")
  private String actorName;

  private String action;
  private String detail;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }

  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }

  public String getActorName() { return actorName; }
  public void setActorName(String actorName) { this.actorName = actorName; }

  public String getAction() { return action; }
  public void setAction(String action) { this.action = action; }

  public String getDetail() { return detail; }
  public void setDetail(String detail) { this.detail = detail; }

  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}