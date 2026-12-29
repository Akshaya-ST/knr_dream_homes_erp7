package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.Notification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.time.LocalDateTime;

public interface NotificationRepository extends JpaRepository<Notification, Integer> {
  List<Notification> findByUserRoleOrUserIdOrderByCreatedAtDesc(String userRole, String userId);

  boolean existsByUserIdAndTitleAndBodyAndCreatedAtAfter(
      String userId, String title, String body, LocalDateTime createdAt);

  boolean existsByUserRoleAndTitleAndBodyAndCreatedAtAfter(
      String userRole, String title, String body, LocalDateTime createdAt);
}
