package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.Notification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface NotificationRepository extends JpaRepository<Notification, Integer> {
  List<Notification> findByUserRoleOrUserIdOrderByCreatedAtDesc(String userRole, String userId);
}
