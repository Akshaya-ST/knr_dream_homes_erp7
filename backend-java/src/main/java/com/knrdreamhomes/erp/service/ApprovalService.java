package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.ApprovalRequest;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.ApprovalRequestRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Set;
import java.util.UUID;

@Service
public class ApprovalService {

  private static final Set<String> VALID_DECISIONS = Set.of("PROCEEDED", "APPROVED", "TERMINATED", "REJECTED", "NEED REVIEW");

  private final ApprovalRequestRepository repo;
  private final UserRepository users;
  private final AuditService audit;
  private final NotificationService notificationService;

  public ApprovalService(
      ApprovalRequestRepository repo,
      UserRepository users,
      AuditService audit,
      NotificationService notificationService) {
    this.repo = repo;
    this.users = users;
    this.audit = audit;
    this.notificationService = notificationService;
  }

  public List<ApprovalRequest> list(String status) {
    if (status == null || status.isBlank()) {
      return repo.findAllByOrderByCreatedAtDesc();
    }
    return repo.findByStatusOrderByCreatedAtDesc(status.trim().toUpperCase());
  }

  public List<ApprovalRequest> listBySender(String senderId) {
    return repo.findBySenderIdOrderByCreatedAtDesc(senderId);
  }

  @Transactional
  public ApprovalRequest create(ApprovalRequest req, String actorId) {
    if (req.getTitle() == null || req.getTitle().isBlank()) {
      throw new IllegalArgumentException("Approval title is required");
    }
    User sender = users.findById(actorId)
        .orElseThrow(() -> new NoSuchElementException("Sender not found"));
    String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase();
    req.setId("APR-" + suffix);
    req.setSenderId(sender.getId());
    req.setSenderName(sender.getFullName());
    req.setSenderRole(sender.getDesignation());
    req.setStatus("PENDING");
    req.setCreatedAt(LocalDateTime.now());
    if (req.getAttachments() == null) {
      req.setAttachments(new String[0]);
    }
    ApprovalRequest saved = repo.save(req);
    audit.log(actorId, sender.getFullName(), "approval", "Submitted approval " + saved.getId() + ": " + saved.getTitle());
    notificationService.notifyRole(
        "managingDirector",
        "Approval request submitted",
        sender.getFullName() + " submitted: " + saved.getTitle(),
        "approval",
        "high");
    return saved;
  }

  @Transactional
  public ApprovalRequest respond(String id, String status, String reason, String actorId) {
    ApprovalRequest existing = repo.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Approval request not found: " + id));
    String normalized = status == null ? "" : status.trim().toUpperCase();
    if (!VALID_DECISIONS.contains(normalized)) {
      throw new IllegalArgumentException("Invalid status. Allowed: " + VALID_DECISIONS);
    }
    existing.setStatus(normalized);
    existing.setResponseReason(reason);
    existing.setRespondedAt(LocalDateTime.now());
    ApprovalRequest saved = repo.save(existing);

    String auditAction = (normalized.equals("TERMINATED") || normalized.equals("REJECTED")) ? "rejection" : "approval";
    audit.log(actorId, actorId, auditAction, "Approval " + id + " marked " + normalized);
    notificationService.notifyUser(
        existing.getSenderId(),
        "Approval decision updated",
        "Your request '" + existing.getTitle() + "' was marked " + normalized
            + (reason == null || reason.isBlank() ? "." : ". Remarks: " + reason.trim()),
        "approval",
        "high");
    return saved;
  }
}
