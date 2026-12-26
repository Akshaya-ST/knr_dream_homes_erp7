package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.AuditLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface AuditLogRepository extends JpaRepository<AuditLog, String> {
  List<AuditLog> findAllByOrderByCreatedAtDesc();
  List<AuditLog> findByUserIdOrderByCreatedAtDesc(String userId);
} 