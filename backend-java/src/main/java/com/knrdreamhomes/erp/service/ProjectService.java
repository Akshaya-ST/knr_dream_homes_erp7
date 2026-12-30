package com.knrdreamhomes.erp.service;

import java.util.List;
import java.util.NoSuchElementException;
import java.util.Objects;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.ProjectAssignment;
import com.knrdreamhomes.erp.model.ProjectAssignmentId;
import com.knrdreamhomes.erp.model.ProjectDocument;
import com.knrdreamhomes.erp.model.ProjectStage;
import com.knrdreamhomes.erp.model.ProjectMessage;
import com.knrdreamhomes.erp.repository.ProjectMessageRepository;
import com.knrdreamhomes.erp.repository.ProjectAssignmentRepository;
import com.knrdreamhomes.erp.repository.ProjectDocumentRepository;
import com.knrdreamhomes.erp.repository.ProjectRepository;
import com.knrdreamhomes.erp.repository.ProjectStageRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.model.User;

@Service
public class ProjectService {

  private final ProjectRepository projects;
  private final ProjectStageRepository stages;
  private final ProjectDocumentRepository documents;
  private final ProjectAssignmentRepository assignments;
  private final AuditService audit;
  private final NotificationService notificationService;
  private final UserRepository users;
  private final ProjectMessageRepository messages;
  private final ProjectActivityService projectActivity;

  public ProjectService(
      ProjectRepository projects,
      ProjectStageRepository stages,
      ProjectDocumentRepository documents,
      ProjectAssignmentRepository assignments,
      AuditService audit,
      NotificationService notificationService,
      UserRepository users,
      ProjectMessageRepository messages,
      ProjectActivityService projectActivity) {
    this.projects = projects;
    this.stages = stages;
    this.documents = documents;
    this.assignments = assignments;
    this.audit = audit;
    this.notificationService = notificationService;
    this.users = users;
    this.messages = messages;
    this.projectActivity = projectActivity;
  }

  public List<Project> listAll() {
    return projects.findAllByOrderByCreatedAtDesc();
  }

  public List<Project> listForUser(String userId) {
    java.util.Set<String> projectIds = new java.util.LinkedHashSet<>();
    assignments.findByUserId(userId).stream()
        .map(ProjectAssignment::getProjectId)
        .filter(Objects::nonNull)
        .forEach(projectIds::add);

    // Keep compatibility with accounts created before project_assignments
    // became the authoritative assignment table.
    users.findById(userId).ifPresent(user -> {
      String[] legacyIds = user.getAssignedProjectIds();
      if (legacyIds != null) {
        java.util.Arrays.stream(legacyIds)
            .filter(Objects::nonNull)
            .map(String::trim)
            .filter(id -> !id.isEmpty())
            .forEach(projectIds::add);
      }
    });

    return projects.findAllById(projectIds).stream()
        .sorted((a, b) -> {
          if (a.getCreatedAt() == null) return 1;
          if (b.getCreatedAt() == null) return -1;
          return b.getCreatedAt().compareTo(a.getCreatedAt());
        })
        .toList();
  }

  private boolean isUserAssigned(String projectId, String userId) {
    if (projectId == null || userId == null || userId.isBlank()) return false;
    if (assignments.existsByProjectIdAndUserId(projectId, userId)) return true;
    return users.findById(userId).map(user -> {
      String[] ids = user.getAssignedProjectIds();
      return ids != null && java.util.Arrays.stream(ids)
          .filter(Objects::nonNull)
          .anyMatch(id -> id.trim().equalsIgnoreCase(projectId.trim()));
    }).orElse(false);
  }

  public void requireProjectAccess(String projectId, String userId, String role) {
    if (role == null || userId == null) {
      throw new SecurityException("Authentication is required");
    }
    if (!java.util.Set.of("employee", "trainee", "siteEngineer", "client").contains(role)) return;
    if (!isUserAssigned(projectId, userId)) {
      throw new SecurityException("You are not assigned to this project");
    }
  }

  public void requireUserAssignedToProject(String projectId, String userId) {
    getById(projectId);
    if (!isUserAssigned(projectId, userId)) {
      throw new SecurityException("The task assignee must be assigned to this project");
    }
  }

  public List<com.knrdreamhomes.erp.model.ProjectActivity> listActivity(String projectId) {
    getById(projectId);
    return projectActivity.listForProject(projectId);
  }

  public Project getById(String id) {
    String requiredId = Objects.requireNonNull(id, "Project id is required");
    return projects.findById(requiredId)
        .orElseThrow(() -> new NoSuchElementException("Project not found: " + requiredId));
  }

  @Transactional
  public Project create(Project project, String actorId) {
    if (project.getName() == null || project.getName().isBlank()) {
      throw new IllegalArgumentException("Project name is required");
    }
    if (project.getId() == null || project.getId().isBlank()) {
      String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase();
      project.setId("PRJ-" + suffix);
    }
    Project saved = projects.save(project);
    audit.log(actorId, actorId, "projectAllocated", "Created project " + saved.getId() + " - " + saved.getName());
    projectActivity.record(saved.getId(), actorId, "PROJECT_CREATED",
        "Project created", "Project " + saved.getName() + " was created.");
    return saved;
  }

  @Transactional
  public Project update(String id, Project patch, String actorId) {
    Project existing = getById(id);
    java.util.List<String> changedFields = new java.util.ArrayList<>();
    if (patch.getName() != null && !patch.getName().isBlank() && !patch.getName().equals(existing.getName())) changedFields.add("name");
    if (patch.getClient() != null && !patch.getClient().equals(existing.getClient())) changedFields.add("client");
    if (patch.getClientMobile() != null && !patch.getClientMobile().equals(existing.getClientMobile())) changedFields.add("client contact number");
    if (patch.getClientEmail() != null && !patch.getClientEmail().equals(existing.getClientEmail())) changedFields.add("client email");
    if (patch.getManager() != null && !patch.getManager().equals(existing.getManager())) changedFields.add("manager");
    if (patch.getSiteEngineer() != null && !patch.getSiteEngineer().equals(existing.getSiteEngineer())) changedFields.add("site engineer");
    if (patch.getStatus() != null && !patch.getStatus().equals(existing.getStatus())) changedFields.add("status");
    if (patch.getTargetDate() != null && !patch.getTargetDate().equals(existing.getTargetDate())) changedFields.add("target date");
    if (patch.getCompletedOn() != null && !patch.getCompletedOn().equals(existing.getCompletedOn())) changedFields.add("completion date");
    if (patch.getRevisedContractValue() > 0 && patch.getRevisedContractValue() != existing.getRevisedContractValue()) changedFields.add("revised contract value");
    if (patch.getName() != null && !patch.getName().isBlank()) existing.setName(patch.getName());
    if (patch.getClient() != null) existing.setClient(patch.getClient());
    if (patch.getClientMobile() != null) existing.setClientMobile(patch.getClientMobile());
    if (patch.getClientEmail() != null) existing.setClientEmail(patch.getClientEmail());
    if (patch.getManager() != null) existing.setManager(patch.getManager());
    if (patch.getSiteEngineer() != null) existing.setSiteEngineer(patch.getSiteEngineer());
    if (patch.getStatus() != null && !patch.getStatus().isBlank()) existing.setStatus(patch.getStatus());
    if (patch.getTargetDate() != null) existing.setTargetDate(patch.getTargetDate());
    if (patch.getCompletedOn() != null) existing.setCompletedOn(patch.getCompletedOn());
    if (patch.getRevisedContractValue() > 0) existing.setRevisedContractValue(patch.getRevisedContractValue());
    Project saved = projects.save(Objects.requireNonNull(existing, "Project is required"));
    audit.log(actorId, actorId, "workAssigned", "Updated project " + saved.getId());
    if (!changedFields.isEmpty()) {
      projectActivity.record(id, actorId, "PROJECT_UPDATED",
          "Project details updated", "Updated fields: " + String.join(", ", changedFields) + ".");
    }
    return saved;
  }

  public List<ProjectStage> listStages(String projectId) {
    getById(projectId);
    return stages.findByProjectIdOrderByStageNumberAsc(projectId);
  }

  @Transactional
  public ProjectStage updateStage(String projectId, int stageNumber, ProjectStage patch, String actorId) {
    ProjectStage stage = stages.findByProjectIdAndStageNumber(projectId, stageNumber)
        .orElseThrow(() -> new NoSuchElementException("Stage " + stageNumber + " not found for project " + projectId));
    int previousProgress = stage.getProgress();
    String previousInspection = stage.getInspectionStatus();
    String previousApproval = stage.getApprovalStatus();
    stage.setProgress(Math.max(0, Math.min(100, patch.getProgress())));
    if (patch.getCompletedQty() != null) stage.setCompletedQty(patch.getCompletedQty());
    if (patch.getActualCost() >= 0) stage.setActualCost(patch.getActualCost());
    if (patch.getInspectionStatus() != null) stage.setInspectionStatus(patch.getInspectionStatus());
    if (patch.getApprovalStatus() != null) stage.setApprovalStatus(patch.getApprovalStatus());
    if (patch.getRemarks() != null) stage.setRemarks(patch.getRemarks());
    if (patch.getInspectionRemarks() != null) stage.setInspectionRemarks(patch.getInspectionRemarks());
    if (patch.getActualStart() != null) stage.setActualStart(patch.getActualStart());
    if (patch.getActualFinish() != null) stage.setActualFinish(patch.getActualFinish());
    ProjectStage saved = stages.save(stage);
    audit.log(actorId, actorId, "workAssigned", "Updated stage " + stageNumber + " of " + projectId);
    String activityDetail = "Progress: " + previousProgress + "% to " + saved.getProgress() + "%.";
    if (!Objects.equals(previousInspection, saved.getInspectionStatus())) {
      activityDetail += " Inspection status: " + saved.getInspectionStatus() + ".";
    }
    if (!Objects.equals(previousApproval, saved.getApprovalStatus())) {
      activityDetail += " Approval status: " + saved.getApprovalStatus() + ".";
    }
    projectActivity.record(projectId, actorId, "STAGE_UPDATED",
        "Project stage updated: " + (saved.getName() == null ? stageNumber : saved.getName()),
        activityDetail);
    Project project = getById(projectId);
    String stageTitle = saved.getName() == null || saved.getName().isBlank()
        ? "Stage " + stageNumber : saved.getName();
    for (ProjectAssignment assignment : assignments.findByProjectId(projectId)) {
      notificationService.notifyUser(
          assignment.getUserId(),
          "Project stage updated",
          project.getName() + ": " + stageTitle + " is now " + saved.getProgress() + "% complete.",
          "milestone",
          "normal");
    }
    return saved;
  }

  public List<ProjectDocument> listDocuments(String projectId) {
    getById(projectId);
    return documents.findByProjectIdAndCurrentVersionTrueOrderByUploadedAtDesc(projectId);
  }

  public ProjectDocument getDocument(String projectId, Integer documentId) {
    return documents.findById(documentId)
        .filter(document -> projectId.equals(document.getProjectId()))
        .orElseThrow(() -> new NoSuchElementException("Project document not found"));
  }

  public List<ProjectMessage> listMessages(String projectId) {
    getById(projectId);
    return messages.findByProjectIdOrderByCreatedAtAsc(projectId);
  }

  @Transactional
  public ProjectMessage addMessage(String projectId, String message, String senderId, String senderRole) {
    getById(projectId);
    String trimmed = message == null ? "" : message.trim();
    if (trimmed.isEmpty() || trimmed.length() > 4000) {
      throw new IllegalArgumentException("Message must contain 1 to 4000 characters.");
    }
    User sender = users.findById(senderId)
        .orElseThrow(() -> new NoSuchElementException("Sender account not found"));
    ProjectMessage record = new ProjectMessage();
    record.setProjectId(projectId);
    record.setSenderId(senderId);
    record.setSenderName(sender.getFullName());
    record.setSenderRole(senderRole);
    record.setMessage(trimmed);
    ProjectMessage saved = messages.save(record);
    projectActivity.record(projectId, senderId, "MESSAGE_SENT",
        "Project message posted", "A message was added to the project conversation.");
    Project project = getById(projectId);
    for (ProjectAssignment assignment : assignments.findByProjectId(projectId)) {
      if (!senderId.equals(assignment.getUserId())) {
        notificationService.notifyUser(
            assignment.getUserId(),
            "New project message",
            project.getName() + ": " + sender.getFullName() + " sent a message.",
            "message",
            "normal");
      }
    }
    return saved;
  }

  @Transactional
  public ProjectDocument addDocument(String projectId, ProjectDocument doc, String actorId) {
    getById(projectId);
    doc.setProjectId(projectId);
    doc.setUploadedBy(actorId);
    if (doc.getDocumentGroupId() == null || doc.getDocumentGroupId().isBlank()) {
      doc.setDocumentGroupId(java.util.UUID.randomUUID().toString());
      doc.setVersionNumber(1);
      doc.setCurrentVersion(true);
    }
    ProjectDocument saved = documents.save(doc);
    projectActivity.record(projectId, actorId, "DOCUMENT_UPLOADED",
        "Project document uploaded", "Uploaded " + saved.getFileName() + " (" + saved.getCategory() + ").");
    return saved;
  }

  @Transactional
  public ProjectDocument addDocumentVersion(String projectId, Integer previousDocumentId,
      ProjectDocument nextVersion, String actorId) {
    ProjectDocument previous = getDocument(projectId, previousDocumentId);
    ProjectDocument current = documents
        .findFirstByProjectIdAndDocumentGroupIdAndCurrentVersionTrue(
            projectId, previous.getDocumentGroupId())
        .orElse(previous);
    current.setCurrentVersion(false);
    documents.save(current);
    nextVersion.setDocumentGroupId(current.getDocumentGroupId());
    nextVersion.setVersionNumber(current.getVersionNumber() + 1);
    nextVersion.setCurrentVersion(true);
    return addDocument(projectId, nextVersion, actorId);
  }

  public List<ProjectDocument> listDocumentVersions(String projectId, Integer documentId) {
    ProjectDocument document = getDocument(projectId, documentId);
    return documents.findByProjectIdAndDocumentGroupIdOrderByVersionNumberDesc(
        projectId, document.getDocumentGroupId());
  }

  public List<ProjectAssignment> listAssignments(String projectId) {
    getById(projectId);
    return assignments.findByProjectId(projectId);
  }

  @Transactional
  public ProjectAssignment assignUser(String projectId, String userId, String actorId) {
    Project project = getById(projectId);
    User user = users.findById(userId)
        .orElseThrow(() -> new NoSuchElementException("User not found: " + userId));
    if (!user.isActive()) {
      throw new IllegalArgumentException("Inactive users cannot be assigned to projects");
    }
    if ("superAdmin".equals(user.getRole())) {
      throw new IllegalArgumentException("System Admin accounts cannot be assigned to projects");
    }
    if (assignments.existsByProjectIdAndUserId(projectId, userId)) {
      throw new IllegalArgumentException("This user is already assigned to the project");
    }
    ProjectAssignment a = new ProjectAssignment();
    a.setProjectId(projectId);
    a.setUserId(userId);
    a.setAssignedBy(actorId);
    ProjectAssignment saved = assignments.save(a);
    projectActivity.record(projectId, actorId, "USER_ASSIGNED",
        "Project member assigned", user.getFullName() + " was assigned to this project.");
    String[] current = user.getAssignedProjectIds() == null ? new String[0] : user.getAssignedProjectIds();
    if (java.util.Arrays.stream(current).noneMatch(projectId::equals)) {
      String[] updated = java.util.Arrays.copyOf(current, current.length + 1);
      updated[current.length] = projectId;
      user.setAssignedProjectIds(updated);
      users.save(user);
    }
    audit.log(actorId, actorId, "projectAllocated", "Assigned " + userId + " to " + projectId);
    notificationService.notifyUser(
        userId,
        "Project assigned",
        "You have been assigned to project " + project.getName() + ".",
        "milestone",
        "high");
    return saved;
  }

  @Transactional
  public void removeUserAssignment(String projectId, String userId, String actorId) {
    getById(projectId);
    ProjectAssignmentId assignmentId = new ProjectAssignmentId();
    assignmentId.setProjectId(projectId);
    assignmentId.setUserId(userId);
    User removedUser = users.findById(userId).orElse(null);
    if (!assignments.existsById(assignmentId) && !isUserAssigned(projectId, userId)) {
      throw new NoSuchElementException("Project assignment not found");
    }
    if (assignments.existsById(assignmentId)) {
      assignments.deleteById(assignmentId);
    }
    projectActivity.record(projectId, actorId, "USER_UNASSIGNED",
        "Project member removed",
        (removedUser == null ? "A member" : removedUser.getFullName()) + " was removed from this project.");
    users.findById(userId).ifPresent(user -> {
      String[] current = user.getAssignedProjectIds() == null ? new String[0] : user.getAssignedProjectIds();
      user.setAssignedProjectIds(java.util.Arrays.stream(current)
          .filter(id -> !projectId.equals(id))
          .toArray(String[]::new));
      users.save(user);
    });
    audit.log(actorId, actorId, "projectAllocated", "Removed " + userId + " from " + projectId);
  }
}