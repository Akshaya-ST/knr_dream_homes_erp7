package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.LocalDateTime;

@Entity
@Table(name = "approval_requests")
public class ApprovalRequest {
  @Id
  private String id;

  @Column(name = "sender_id")
  private String senderId;

  @Column(name = "sender_name")
  private String senderName;

  @Column(name = "sender_role")
  private String senderRole;

  private String title;
  private String message;
  private long amount;

  @JdbcTypeCode(SqlTypes.ARRAY)
  @Column(columnDefinition = "text[]")
  private String[] attachments = new String[0];

  private String status = "PENDING";

  @Column(name = "response_reason")
  private String responseReason;

  @Column(name = "created_at")
  private LocalDateTime createdAt = LocalDateTime.now();

  @Column(name = "responded_at")
  private LocalDateTime respondedAt;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }

  public String getSenderId() { return senderId; }
  public void setSenderId(String senderId) { this.senderId = senderId; }

  public String getSenderName() { return senderName; }
  public void setSenderName(String senderName) { this.senderName = senderName; }

  public String getSenderRole() { return senderRole; }
  public void setSenderRole(String senderRole) { this.senderRole = senderRole; }

  public String getTitle() { return title; }
  public void setTitle(String title) { this.title = title; }

  public String getMessage() { return message; }
  public void setMessage(String message) { this.message = message; }

  public long getAmount() { return amount; }
  public void setAmount(long amount) { this.amount = amount; }

  public String[] getAttachments() { return attachments; }
  public void setAttachments(String[] attachments) { this.attachments = attachments; }

  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }

  public String getResponseReason() { return responseReason; }
  public void setResponseReason(String responseReason) { this.responseReason = responseReason; }

  public LocalDateTime getCreatedAt() { return createdAt; }
  public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

  public LocalDateTime getRespondedAt() { return respondedAt; }
  public void setRespondedAt(LocalDateTime respondedAt) { this.respondedAt = respondedAt; }
}