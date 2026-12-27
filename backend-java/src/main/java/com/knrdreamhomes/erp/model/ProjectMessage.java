package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "project_messages")
public class ProjectMessage {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id", nullable = false)
  private String projectId;

  @Column(name = "sender_id", nullable = false)
  private String senderId;

  @Column(name = "sender_name", nullable = false)
  private String senderName;

  @Column(name = "sender_role", nullable = false)
  private String senderRole;

  @Column(nullable = false, length = 4000)
  private String message;

  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getSenderId() { return senderId; }
  public void setSenderId(String senderId) { this.senderId = senderId; }
  public String getSenderName() { return senderName; }
  public void setSenderName(String senderName) { this.senderName = senderName; }
  public String getSenderRole() { return senderRole; }
  public void setSenderRole(String senderRole) { this.senderRole = senderRole; }
  public String getMessage() { return message; }
  public void setMessage(String message) { this.message = message; }
  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
