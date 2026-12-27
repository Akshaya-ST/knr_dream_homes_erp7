package com.knrdreamhomes.erp.service;

import java.time.LocalDateTime;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.model.Notification;
import com.knrdreamhomes.erp.repository.NotificationRepository;

@Service
public class NotificationService {

  private final NotificationRepository notifications;

  public NotificationService(NotificationRepository notifications) {
    this.notifications = notifications;
  }

  @Transactional
  public Notification notifyUser(
      String userId, String title, String body, String kind, String priority) {
    if (userId == null || userId.isBlank()) return null;
    return save(null, userId, title, body, kind, priority);
  }

  @Transactional
  public Notification notifyRole(
      String role, String title, String body, String kind, String priority) {
    if (role == null || role.isBlank()) return null;
    return save(role, null, title, body, kind, priority);
  }

  private Notification save(
      String role, String userId, String title, String body, String kind, String priority) {
    Notification notification = new Notification();
    notification.setUserRole(role);
    notification.setUserId(userId);
    notification.setTitle(title == null || title.isBlank() ? "KNR ERP update" : title.trim());
    notification.setBody(body == null ? "" : body.trim());
    notification.setKind(kind == null || kind.isBlank() ? "task" : kind.trim());
    notification.setPriority("high".equalsIgnoreCase(priority) ? "high" : "normal");
    notification.setRead(false);
    notification.setCreatedAt(LocalDateTime.now());
    notification.setTimeLabel("Just now");
    return notifications.save(notification);
  }
}
