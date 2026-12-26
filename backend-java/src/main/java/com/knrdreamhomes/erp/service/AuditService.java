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
  public AuditService(AuditLogRepository repo) { this.repo = repo; }

  public void log(String userId, String actorName, String action, String detail) {
    AuditLog log = new AuditLog();
    log.setId("AUD-" + UUID.randomUUID().toString().substring(0, 6));
    log.setUserId(userId);
    log.setActorName(actorName);
    log.setAction(action);
    log.setDetail(detail);
    log.setCreatedAt(LocalDateTime.now());
    repo.save(log);
  }

  public List<AuditLog> all() { return repo.findAllByOrderByCreatedAtDesc(); }
  public List<AuditLog> myLogs(String userId) { return repo.findByUserIdOrderByCreatedAtDesc(userId); }
}