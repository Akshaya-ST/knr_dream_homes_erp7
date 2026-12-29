package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.ProjectResourceAllocation;
import com.knrdreamhomes.erp.model.ProjectRisk;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.ProjectResourceAllocationRepository;
import com.knrdreamhomes.erp.repository.ProjectRiskRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Set;

@Service
public class ProjectGovernanceService {
  private static final Set<String> RISK_STATUSES = Set.of("OPEN", "MITIGATING", "RESOLVED", "CLOSED");
  private final ProjectResourceAllocationRepository allocations;
  private final ProjectRiskRepository risks;
  private final UserRepository users;
  private final ProjectService projects;
  private final AuditService audit;
  private final ProjectActivityService activity;
  private final NotificationService notifications;

  public ProjectGovernanceService(ProjectResourceAllocationRepository allocations,
      ProjectRiskRepository risks, UserRepository users, ProjectService projects,
      AuditService audit, ProjectActivityService activity, NotificationService notifications) {
    this.allocations = allocations;
    this.risks = risks;
    this.users = users;
    this.projects = projects;
    this.audit = audit;
    this.activity = activity;
    this.notifications = notifications;
  }

  public List<ProjectResourceAllocation> listAllocations(String projectId) {
    projects.getById(projectId);
    return allocations.findByProjectIdOrderByStartDateAsc(projectId);
  }

  @Transactional
  public ProjectResourceAllocation saveAllocation(String projectId, ProjectResourceAllocation patch,
      String actorId) {
    validateAllocation(patch);
    projects.requireUserAssignedToProject(projectId, patch.getUserId());
    User user = users.findById(patch.getUserId())
        .orElseThrow(() -> new NoSuchElementException("Employee not found"));
    if (!user.isActive() || "client".equals(user.getRole()) || "superAdmin".equals(user.getRole())) {
      throw new IllegalArgumentException("Select an active internal employee or project team member");
    }
    ensureCapacity(patch, null);
    patch.setId(null);
    patch.setProjectId(projectId);
    patch.setCreatedBy(actorId);
    patch.setCreatedAt(LocalDateTime.now());
    patch.setUpdatedAt(LocalDateTime.now());
    ProjectResourceAllocation saved = allocations.save(patch);
    activity.record(projectId, actorId, "RESOURCE_ALLOCATED", "Resource allocation created",
        user.getFullName() + " allocated at " + saved.getAllocationPercent() + "% from "
            + saved.getStartDate() + " to " + saved.getEndDate() + ".");
    audit.log(actorId, actorId, "projectAllocated", "Allocated " + user.getFullName()
        + " at " + saved.getAllocationPercent() + "% to " + projectId);
    notifications.notifyUser(user.getId(), "Project resource allocation",
        "Your allocation for " + projects.getById(projectId).getName() + " is "
            + saved.getAllocationPercent() + "% from " + saved.getStartDate() + ".",
        "project", "normal");
    return saved;
  }

  @Transactional
  public ProjectResourceAllocation updateAllocation(String projectId, Long id,
      ProjectResourceAllocation patch, String actorId) {
    ProjectResourceAllocation existing = allocations.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Resource allocation not found"));
    if (!projectId.equals(existing.getProjectId())) throw new SecurityException("Allocation does not belong to this project");
    validateAllocation(patch);
    projects.requireUserAssignedToProject(projectId, patch.getUserId());
    ensureCapacity(patch, id);
    existing.setUserId(patch.getUserId());
    existing.setAllocationPercent(patch.getAllocationPercent());
    existing.setStartDate(patch.getStartDate());
    existing.setEndDate(patch.getEndDate());
    existing.setNotes(patch.getNotes());
    existing.setUpdatedAt(LocalDateTime.now());
    ProjectResourceAllocation saved = allocations.save(existing);
    activity.record(projectId, actorId, "RESOURCE_ALLOCATION_UPDATED", "Resource allocation updated",
        "Allocation " + id + " updated to " + saved.getAllocationPercent() + "%.");
    audit.log(actorId, actorId, "projectAllocated", "Updated resource allocation " + id + " in " + projectId);
    return saved;
  }

  @Transactional
  public void deleteAllocation(String projectId, Long id, String actorId) {
    ProjectResourceAllocation existing = allocations.findById(id)
        .orElseThrow(() -> new NoSuchElementException("Resource allocation not found"));
    if (!projectId.equals(existing.getProjectId())) throw new SecurityException("Allocation does not belong to this project");
    allocations.delete(existing);
    activity.record(projectId, actorId, "RESOURCE_ALLOCATION_REMOVED", "Resource allocation removed",
        "Allocation " + id + " for user " + existing.getUserId() + " was removed.");
    audit.log(actorId, actorId, "projectAllocated", "Removed resource allocation " + id + " from " + projectId);
  }

  private void validateAllocation(ProjectResourceAllocation a) {
    if (a.getUserId() == null || a.getUserId().isBlank()) throw new IllegalArgumentException("Employee is required");
    if (a.getAllocationPercent() < 1 || a.getAllocationPercent() > 100) throw new IllegalArgumentException("Allocation must be between 1 and 100 percent");
    if (a.getStartDate() == null || a.getEndDate() == null || a.getEndDate().isBefore(a.getStartDate())) {
      throw new IllegalArgumentException("A valid allocation start and end date are required");
    }
    if (a.getNotes() != null && a.getNotes().length() > 500) throw new IllegalArgumentException("Allocation notes must be 500 characters or fewer");
  }

  private void ensureCapacity(ProjectResourceAllocation candidate, Long excludeId) {
    int overlapping = allocations.findByUserId(candidate.getUserId()).stream()
        .filter(a -> excludeId == null || !excludeId.equals(a.getId()))
        .filter(a -> !a.getEndDate().isBefore(candidate.getStartDate())
            && !a.getStartDate().isAfter(candidate.getEndDate()))
        .mapToInt(ProjectResourceAllocation::getAllocationPercent).sum();
    if (overlapping + candidate.getAllocationPercent() > 100) {
      throw new IllegalArgumentException("This employee would exceed 100% total allocation during the selected dates");
    }
  }

  public List<ProjectRisk> listRisks(String projectId) {
    projects.getById(projectId);
    return risks.findByProjectIdOrderByUpdatedAtDesc(projectId);
  }

  @Transactional
  public ProjectRisk createRisk(String projectId, ProjectRisk patch, String actorId) {
    validateRisk(patch);
    validateRiskOwner(projectId, patch.getOwnerId());
    patch.setId(null);
    patch.setProjectId(projectId);
    patch.setCreatedBy(actorId);
    patch.setCreatedAt(LocalDateTime.now());
    patch.setUpdatedAt(LocalDateTime.now());
    ProjectRisk saved = risks.save(patch);
    activity.record(projectId, actorId, "PROJECT_RISK_CREATED", "Project risk recorded",
        saved.getTitle() + " • score " + saved.getRiskScore() + "/25 • " + saved.getStatus());
    audit.log(actorId, actorId, "projectRisk", "Created project risk " + saved.getTitle() + " in " + projectId);
    if (saved.getOwnerId() != null) notifications.notifyUser(saved.getOwnerId(),
        "Project risk assigned", "You are responsible for mitigating: " + saved.getTitle(),
        "project", "high");
    return saved;
  }

  @Transactional
  public ProjectRisk updateRisk(String projectId, Long id, ProjectRisk patch, String actorId) {
    ProjectRisk existing = risks.findById(id).orElseThrow(() -> new NoSuchElementException("Project risk not found"));
    if (!projectId.equals(existing.getProjectId())) throw new SecurityException("Risk does not belong to this project");
    validateRisk(patch);
    validateRiskOwner(projectId, patch.getOwnerId());
    existing.setTitle(patch.getTitle().trim());
    existing.setDescription(patch.getDescription());
    existing.setCategory(patch.getCategory().trim());
    existing.setLikelihood(patch.getLikelihood());
    existing.setImpact(patch.getImpact());
    existing.setMitigationPlan(patch.getMitigationPlan());
    existing.setOwnerId(patch.getOwnerId());
    existing.setTargetDate(patch.getTargetDate());
    existing.setStatus(patch.getStatus().toUpperCase());
    existing.setUpdatedAt(LocalDateTime.now());
    ProjectRisk saved = risks.save(existing);
    activity.record(projectId, actorId, "PROJECT_RISK_UPDATED", "Project risk updated",
        saved.getTitle() + " • score " + saved.getRiskScore() + "/25 • " + saved.getStatus());
    audit.log(actorId, actorId, "projectRisk", "Updated project risk " + id + " in " + projectId);
    if (saved.getOwnerId() != null) notifications.notifyUser(saved.getOwnerId(),
        "Project risk updated", "Risk details updated: " + saved.getTitle(), "project", "normal");
    return saved;
  }

  @Transactional
  public void deleteRisk(String projectId, Long id, String actorId) {
    ProjectRisk existing = risks.findById(id).orElseThrow(() -> new NoSuchElementException("Project risk not found"));
    if (!projectId.equals(existing.getProjectId())) throw new SecurityException("Risk does not belong to this project");
    risks.delete(existing);
    activity.record(projectId, actorId, "PROJECT_RISK_DELETED", "Project risk removed", existing.getTitle());
    audit.log(actorId, actorId, "projectRisk", "Deleted project risk " + id + " from " + projectId);
  }

  private void validateRiskOwner(String projectId, String ownerId) {
    if (ownerId == null || ownerId.isBlank()) return;
    projects.requireUserAssignedToProject(projectId, ownerId);
  }

  private void validateRisk(ProjectRisk r) {
    if (r.getTitle() == null || r.getTitle().isBlank() || r.getTitle().length() > 160)
      throw new IllegalArgumentException("Risk title must contain 1 to 160 characters");
    if (r.getCategory() == null || r.getCategory().isBlank() || r.getCategory().length() > 80)
      throw new IllegalArgumentException("Risk category must contain 1 to 80 characters");
    if (r.getLikelihood() < 1 || r.getLikelihood() > 5 || r.getImpact() < 1 || r.getImpact() > 5)
      throw new IllegalArgumentException("Likelihood and impact must be between 1 and 5");
    if (r.getDescription() != null && r.getDescription().length() > 2000) throw new IllegalArgumentException("Description must be 2,000 characters or fewer");
    if (r.getMitigationPlan() != null && r.getMitigationPlan().length() > 2000) throw new IllegalArgumentException("Mitigation plan must be 2,000 characters or fewer");
    String status = r.getStatus() == null || r.getStatus().isBlank() ? "OPEN" : r.getStatus().toUpperCase();
    if (!RISK_STATUSES.contains(status)) throw new IllegalArgumentException("Status must be OPEN, MITIGATING, RESOLVED, or CLOSED");
    r.setStatus(status);
  }
}
