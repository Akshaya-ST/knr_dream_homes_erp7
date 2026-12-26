package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Notification;
import com.knrdreamhomes.erp.repository.NotificationRepository;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.NoSuchElementException;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

  private final NotificationRepository notifications;

  public NotificationController(NotificationRepository notifications) {
    this.notifications = notifications;
  }

  @GetMapping
  public List<Notification> mine(Authentication auth) {
    return notifications.findByUserRoleOrUserIdOrderByCreatedAtDesc(
        SecurityUtils.role(auth),
        SecurityUtils.userId(auth));
  }

  @PatchMapping("/{id}/read")
  public Notification markRead(@PathVariable Integer id, Authentication auth) {
    Notification n = notifications.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Notification not found: " + id));
    String userId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    boolean allowed = (n.getUserId() != null && n.getUserId().equals(userId))
        || (n.getUserRole() != null && n.getUserRole().equals(role));
    if (!allowed) {
      throw new SecurityException("Cannot modify another user's notification");
    }
    n.setRead(true);
    return notifications.save(n);
  }
}
