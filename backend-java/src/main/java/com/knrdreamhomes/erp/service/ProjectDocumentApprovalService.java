package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.ProjectDocument;
import com.knrdreamhomes.erp.model.ProjectDocumentApproval;
import com.knrdreamhomes.erp.repository.ProjectDocumentApprovalRepository;
import java.time.LocalDateTime;
import java.util.List;
import java.util.NoSuchElementException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProjectDocumentApprovalService {
  private final ProjectDocumentApprovalRepository approvals;
  private final ProjectService projects;

  public ProjectDocumentApprovalService(ProjectDocumentApprovalRepository approvals, ProjectService projects) {
    this.approvals = approvals;
    this.projects = projects;
  }

  public List<ProjectDocumentApproval> history(String projectId, Integer documentId) {
    projects.getDocument(projectId, documentId);
    return approvals.findByProjectIdAndDocumentIdOrderBySubmittedAtDesc(projectId, documentId);
  }

  @Transactional
  public ProjectDocumentApproval submit(String projectId, Integer documentId, String actorId) {
    ProjectDocument document = projects.getDocument(projectId, documentId);
    if (!Boolean.TRUE.equals(document.getCurrentVersion())) {
      throw new IllegalArgumentException("Only the current document version can be submitted.");
    }
    if (approvals.findFirstByProjectIdAndDocumentIdAndStatusOrderBySubmittedAtDesc(
        projectId, documentId, "PENDING").isPresent()) {
      throw new IllegalArgumentException("This document version already has a pending approval.");
    }
    ProjectDocumentApproval record = new ProjectDocumentApproval();
    record.setProjectId(projectId);
    record.setDocumentId(documentId);
    record.setVersionNumber(document.getVersionNumber());
    record.setSubmittedBy(actorId);
    record.setStatus("PENDING");
    return approvals.save(record);
  }

  @Transactional
  public ProjectDocumentApproval review(String projectId, Integer documentId, Long approvalId,
      String decision, String remarks, String reviewerId) {
    ProjectDocumentApproval record = approvals.findById(approvalId)
        .filter(a -> projectId.equals(a.getProjectId()))
        .orElseThrow(() -> new NoSuchElementException("Document approval request not found."));
    if (!documentId.equals(record.getDocumentId())) {
      throw new NoSuchElementException("Approval request does not belong to this document.");
    }
    if (!"PENDING".equals(record.getStatus())) {
      throw new IllegalArgumentException("This approval request has already been reviewed.");
    }
    String normalized = decision == null ? "" : decision.trim().toUpperCase();
    if (!List.of("APPROVED", "REJECTED").contains(normalized)) {
      throw new IllegalArgumentException("Decision must be APPROVED or REJECTED.");
    }
    ProjectDocument document = projects.getDocument(projectId, record.getDocumentId());
    if (!Boolean.TRUE.equals(document.getCurrentVersion())
        || !record.getVersionNumber().equals(document.getVersionNumber())) {
      throw new IllegalArgumentException("A newer document version exists; this request cannot be reviewed.");
    }
    String note = remarks == null ? "" : remarks.trim();
    if ("REJECTED".equals(normalized) && note.isEmpty()) {
      throw new IllegalArgumentException("Remarks are required when rejecting a document.");
    }
    if (note.length() > 2000) throw new IllegalArgumentException("Remarks must be 2000 characters or fewer.");
    record.setStatus(normalized);
    record.setRemarks(note.isEmpty() ? null : note);
    record.setReviewedBy(reviewerId);
    record.setReviewedAt(LocalDateTime.now());
    return approvals.save(record);
  }
}