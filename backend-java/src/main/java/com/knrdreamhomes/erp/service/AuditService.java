package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.AuditLog;
import com.knrdreamhomes.erp.repository.AuditLogRepository;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Service
public class AuditService {

  private final AuditLogRepository repo;

  public AuditService(AuditLogRepository repo) {
    this.repo = repo;
  }

  public void log(String userId, String actorName, String action, String detail) {
    AuditLog log = new AuditLog();
    // 16 chars total ("AUD-" + 12 hex), fits VARCHAR(20) with low collision risk.
    String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase();
    log.setId("AUD-" + suffix);
    log.setUserId(userId);
    log.setActorName(actorName == null || actorName.isBlank() ? "system" : actorName);
    log.setAction(action);
    log.setDetail(detail);
    log.setCreatedAt(LocalDateTime.now());
    repo.save(log);
  }

  public List<AuditLog> all() {
    return repo.findAllByOrderByCreatedAtDesc();
  }

  public List<AuditLog> myLogs(String userId) {
    return repo.findByUserIdOrderByCreatedAtDesc(userId);
  }
}