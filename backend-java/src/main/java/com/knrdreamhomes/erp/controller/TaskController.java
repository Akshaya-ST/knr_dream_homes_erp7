package com.knrdreamhomes.erp.controller;

import java.util.List;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.repository.TaskDependencyRepository;
import com.knrdreamhomes.erp.model.TaskDependency;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.RbacService;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.ProjectActivityService;

@RestController
@RequestMapping("/api/tasks")
public class TaskController {

  private final TaskRepository tasks;
  private final TaskDependencyRepository taskDependencies;
  private final RbacService rbac;
  private final AuditService audit;
  private final NotificationService notificationService;
  private final ProjectService projectService;
  private final ProjectActivityService projectActivity;

  public TaskController(TaskRepository tasks, RbacService rbac, AuditService audit,
      NotificationService notificationService, ProjectService projectService,
      ProjectActivityService projectActivity, TaskDependencyRepository taskDependencies) {
    this.tasks = tasks;
    this.taskDependencies = taskDependencies;
    this.rbac = rbac;
    this.audit = audit;
    this.notificationService = notificationService;
    this.projectService = projectService;
    this.projectActivity = projectActivity;
  }

  @GetMapping
  public List<TaskItem> list(Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (rbac.isAtLeast(role, "projectManager")) {
      return tasks.findAllByOrderByDueDateAsc();
    }
    return tasks.findByAssignedToOrderByDueDateAsc(SecurityUtils.userId(auth));
  }

  @PostMapping
  @Transactional
  public ResponseEntity<TaskItem> create(@RequestBody TaskItem task, Authentication auth) {
    String actorRole = SecurityUtils.role(auth);
    rbac.requirePermission(actorRole, "projects", "edit");
    String actorId = SecurityUtils.userId(auth);
    if (task.getTitle() == null || task.getTitle().isBlank()) {
      throw new IllegalArgumentException("Task title is required");
    }
    if (task.getProjectId() == null || task.getProjectId().isBlank()) {
      throw new IllegalArgumentException("A project must be selected for this task");
    }
    if (task.getStartDate() != null && task.getDueDate() != null && task.getStartDate().isAfter(task.getDueDate())) throw new IllegalArgumentException("Task start date cannot be after its due date.");
    String projectId = task.getProjectId().trim();
    projectService.requireProjectAccess(projectId, actorId, actorRole);
    if (task.getAssignedTo() == null || task.getAssignedTo().isBlank()) {
      throw new IllegalArgumentException("A task assignee is required");
    }
    projectService.requireUserAssignedToProject(projectId, task.getAssignedTo().trim());
    task.setProjectId(projectId);
    task.setAssignedTo(task.getAssignedTo().trim());
    task.setCreatedBy(actorId);
    task.setDone(false);
    task.setApprovalStatus("NOT_SUBMITTED");
    task.setSubmittedAt(null);
    task.setReviewedBy(null);
    task.setReviewedAt(null);
    task.setReviewRemarks(null);
    TaskItem saved = tasks.save(task);
    projectActivity.record(projectId, actorId, "TASK_CREATED",
        "Task assigned: " + saved.getTitle(),
        "Task assigned to " + saved.getAssignedTo() + ".");
    audit.log(actorId, actorId, "workAssigned", "Created task: " + saved.getTitle());
    notificationService.notifyUser(
        saved.getAssignedTo(),
        "New task assigned",
        "You have been assigned: " + saved.getTitle()
            + (saved.getProject() == null || saved.getProject().isBlank() ? "" : " (" + saved.getProject() + ")."),
        "task",
        "high");
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @PatchMapping("/{id}")
  @Transactional
  public TaskItem updateTask(
      @PathVariable Integer id,
      @RequestBody Map<String, Object> body,
      Authentication auth) {
    Integer requiredId = Objects.requireNonNull(id, "Task id is required");
    TaskItem task = tasks.findById(requiredId)
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + requiredId));
    String actorId = SecurityUtils.userId(auth);
    String actorRole = SecurityUtils.role(auth);
    rbac.requirePermission(actorRole, "projects", "edit");

    String projectId = task.getProjectId();
    if (projectId == null || projectId.isBlank()) {
      throw new IllegalArgumentException("Legacy tasks must be linked to a project before editing");
    }
    projectService.requireProjectAccess(projectId, actorId, actorRole);

    boolean assigneeChanged = false;
    boolean deadlineChanged = false;
    boolean startDateChanged = false;
    String previousAssignee = task.getAssignedTo();
    LocalDate previousDueDate = task.getDueDate();
    LocalDate previousStartDate = task.getStartDate();

    if (body.containsKey("assignedTo")) {
      Object rawAssignee = body.get("assignedTo");
      String nextAssignee = rawAssignee == null ? "" : rawAssignee.toString().trim();
      if (nextAssignee.isBlank()) {
        throw new IllegalArgumentException("A task assignee is required");
      }
      projectService.requireUserAssignedToProject(projectId, nextAssignee);
      assigneeChanged = !nextAssignee.equals(previousAssignee);
      task.setAssignedTo(nextAssignee);
    }

    if (body.containsKey("dueDate")) {
      Object rawDueDate = body.get("dueDate");
      LocalDate nextDueDate = rawDueDate == null || rawDueDate.toString().isBlank()
          ? null : LocalDate.parse(rawDueDate.toString());
      deadlineChanged = !Objects.equals(previousDueDate, nextDueDate);
      task.setDueDate(nextDueDate);
    }

    if (body.containsKey("startDate")) {
      Object rawStartDate = body.get("startDate");
      LocalDate nextStartDate = rawStartDate == null || rawStartDate.toString().isBlank()
          ? null : LocalDate.parse(rawStartDate.toString());
      startDateChanged = !Objects.equals(previousStartDate, nextStartDate);
      task.setStartDate(nextStartDate);
    }
    if (task.getStartDate() != null && task.getDueDate() != null && task.getStartDate().isAfter(task.getDueDate())) {
      throw new IllegalArgumentException("Task start date cannot be after its due date.");
    }

    if (!assigneeChanged && !deadlineChanged && !startDateChanged) {
      throw new IllegalArgumentException("No task changes were provided");
    }

    TaskItem saved = tasks.save(task);
    if (assigneeChanged) {
      projectActivity.record(projectId, actorId, "TASK_REASSIGNED",
          "Task reassigned: " + saved.getTitle(),
          "Assignee changed from " + previousAssignee + " to " + saved.getAssignedTo() + ".");
      notificationService.notifyUser(saved.getAssignedTo(), "Task assigned to you",
          "You have been assigned: " + saved.getTitle(), "task", "high");
      if (previousAssignee != null && !previousAssignee.equals(actorId)) {
        notificationService.notifyUser(previousAssignee, "Task reassigned",
            "The task '" + saved.getTitle() + "' has been assigned to another employee.",
            "task", "normal");
      }
    }
    if (deadlineChanged || startDateChanged) {
      projectActivity.record(projectId, actorId, "TASK_SCHEDULE_CHANGED",
          "Task schedule updated: " + saved.getTitle(),
          "Start date: " + previousStartDate + " to " + saved.getStartDate() + "; due date: " + previousDueDate + " to " + saved.getDueDate() + ".");
      if (saved.getAssignedTo() != null) {
        notificationService.notifyUser(saved.getAssignedTo(), "Task schedule updated",
            "The schedule for '" + saved.getTitle() + "' changed. Start: "
                + (saved.getStartDate() == null ? "not set" : saved.getStartDate()) + "; due: "
                + (saved.getDueDate() == null ? "not set" : saved.getDueDate()) + ".",
            "task", "normal");
      }
    }
    audit.log(actorId, actorId, "taskUpdated",
        "Updated task " + saved.getId() + " (assignee/schedule)");
    return saved;
  }

  private void requirePrerequisitesComplete(TaskItem task) {
    List<TaskDependency> edges = taskDependencies.findByTaskIdOrderByCreatedAtAsc(task.getId());
    List<String> blocked = edges.stream().map(edge -> tasks.findById(edge.getDependsOnTaskId()).orElse(null))
        .filter(Objects::nonNull)
        .filter(prerequisite -> !(prerequisite.isDone() && "APPROVED".equals(prerequisite.getApprovalStatus())))
        .map(TaskItem::getTitle).toList();
    if (!blocked.isEmpty()) throw new IllegalArgumentException("Task is blocked by incomplete prerequisites: " + String.join(", ", blocked));
  }

  @PostMapping("/{id}/submit-review")
  @Transactional
  public TaskItem submitForReview(@PathVariable Integer id, Authentication auth) {
    TaskItem task = tasks.findById(Objects.requireNonNull(id, "Task id is required"))
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + id));
    String actorId = SecurityUtils.userId(auth);
    String actorRole = SecurityUtils.role(auth);
    if (!actorId.equals(task.getAssignedTo())) throw new SecurityException("Only the assigned employee can submit this task for review");
    if (task.getProjectId() == null || task.getProjectId().isBlank()) throw new IllegalArgumentException("Link this legacy task to a project before submitting it");
    projectService.requireProjectAccess(task.getProjectId(), actorId, actorRole);
    if ("PENDING_REVIEW".equals(task.getApprovalStatus())) throw new IllegalArgumentException("This task is already awaiting review");
    requirePrerequisitesComplete(task);
    task.setDone(false);
    task.setApprovalStatus("PENDING_REVIEW");
    task.setSubmittedAt(LocalDateTime.now());
    task.setReviewedAt(null); task.setReviewedBy(null); task.setReviewRemarks(null);
    TaskItem saved = tasks.save(task);
    projectActivity.record(task.getProjectId(), actorId, "TASK_SUBMITTED_FOR_REVIEW", "Task submitted for review: " + task.getTitle(), "The assigned employee submitted the task for manager review.");
    audit.log(actorId, actorId, "taskSubmittedForReview", "Submitted task " + id + " for review");
    if (task.getCreatedBy() != null && !task.getCreatedBy().equals(actorId)) notificationService.notifyUser(task.getCreatedBy(), "Task submitted for review", "The task " + task.getTitle() + " is awaiting your review.", "task", "high");
    notificationService.notifyRole("projectManager", "Task awaiting review", "A task was submitted for review: " + task.getTitle(), "task", "high");
    return saved;
  }

  @PatchMapping("/{id}/review")
  @Transactional
  public TaskItem reviewTask(@PathVariable Integer id, @RequestBody Map<String, String> body, Authentication auth) {
    TaskItem task = tasks.findById(Objects.requireNonNull(id, "Task id is required")).orElseThrow(() -> new NoSuchElementException("Task not found: " + id));
    String actorId = SecurityUtils.userId(auth); String actorRole = SecurityUtils.role(auth);
    if (!rbac.isAtLeast(actorRole, "projectManager")) throw new SecurityException("Only project managers can review submitted tasks");
    if (task.getProjectId() == null || task.getProjectId().isBlank()) throw new IllegalArgumentException("This task is not linked to a project");
    projectService.requireProjectAccess(task.getProjectId(), actorId, actorRole);
    if (!"PENDING_REVIEW".equals(task.getApprovalStatus())) throw new IllegalArgumentException("Only tasks awaiting review can be reviewed");
    String decision = body.getOrDefault("decision", "").trim().toUpperCase();
    if (!"APPROVED".equals(decision) && !"REJECTED".equals(decision)) throw new IllegalArgumentException("Decision must be APPROVED or REJECTED");
    String remarks = body.getOrDefault("remarks", "").trim();
    if (remarks.length() > 2000) throw new IllegalArgumentException("Review remarks must be 2000 characters or fewer");
    if ("REJECTED".equals(decision) && remarks.isBlank()) throw new IllegalArgumentException("Remarks are required when rejecting a task");
    if ("APPROVED".equals(decision)) requirePrerequisitesComplete(task);
    task.setApprovalStatus(decision); task.setDone("APPROVED".equals(decision));
    if ("APPROVED".equals(decision)) {
      task.setProgressPercent(100);
      task.setProgressUpdatedAt(LocalDateTime.now());
    }
    task.setReviewedBy(actorId); task.setReviewedAt(LocalDateTime.now()); task.setReviewRemarks(remarks.isBlank() ? null : remarks);
    TaskItem saved = tasks.save(task);
    projectActivity.record(task.getProjectId(), actorId, "APPROVED".equals(decision) ? "TASK_APPROVED" : "TASK_REJECTED", "Task " + decision.toLowerCase() + ": " + task.getTitle(), "Project manager " + decision.toLowerCase() + " the submitted task.");
    audit.log(actorId, actorId, "taskReview", "Task " + id + " " + decision + (remarks.isBlank() ? "" : " with remarks"));
    if (task.getAssignedTo() != null && !task.getAssignedTo().equals(actorId)) notificationService.notifyUser(task.getAssignedTo(), "Task " + decision.toLowerCase(), "Your task " + task.getTitle() + " was " + decision.toLowerCase() + (remarks.isBlank() ? "." : ". Remarks: " + remarks), "task", "high");
    if ("APPROVED".equals(decision)) {
      for (TaskDependency edge : taskDependencies.findByDependsOnTaskId(task.getId())) {
        TaskItem dependent = tasks.findById(edge.getTaskId()).orElse(null);
        if (dependent == null || dependent.isDone() || dependent.getAssignedTo() == null) continue;
        boolean allReady = taskDependencies.findByTaskIdOrderByCreatedAtAsc(dependent.getId()).stream()
            .allMatch(dep -> tasks.findById(dep.getDependsOnTaskId())
                .map(p -> p.isDone() && "APPROVED".equals(p.getApprovalStatus())).orElse(false));
        if (allReady) notificationService.notifyUser(dependent.getAssignedTo(), "Task is now unblocked",
            "All prerequisite tasks for '" + dependent.getTitle() + "' are approved. You can continue this task.",
            "task", "normal");
      }
    }
    return saved;
  }

  @PatchMapping("/{id}/done")
  @Transactional
  public TaskItem setDone(
      @PathVariable Integer id,
      @RequestBody Map<String, Boolean> body,
      Authentication auth) {
    Integer requiredId = Objects.requireNonNull(id, "Task id is required");
    TaskItem task = tasks.findById(requiredId)
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + requiredId));
    String actorId = SecurityUtils.userId(auth);
    if (!actorId.equals(task.getAssignedTo()) && !rbac.isAtLeast(SecurityUtils.role(auth), "projectManager")) {
      throw new SecurityException("Not authorized to update this task");
    }
    Boolean done = body.get("done");
    if (done == null) throw new IllegalArgumentException("done flag is required");
    if (done) {
      throw new SecurityException("Tasks must be submitted and approved through the task review workflow");
    }
    if (task.isDone() && !rbac.isAtLeast(SecurityUtils.role(auth), "projectManager")) {
      throw new SecurityException("Only Project Managers can reopen an approved task");
    }
    boolean changed = task.isDone() != done;
    task.setDone(done);
    if (done) task.setApprovalStatus("APPROVED");
    else if ("APPROVED".equals(task.getApprovalStatus())) {
      task.setApprovalStatus("NOT_SUBMITTED");
      task.setProgressPercent(0);
      task.setProgressUpdatedAt(LocalDateTime.now());
    }
    TaskItem saved = tasks.save(task);
    if (changed && task.getProjectId() != null && !task.getProjectId().isBlank()) {
      projectActivity.record(task.getProjectId(), actorId,
          done ? "TASK_COMPLETED" : "TASK_REOPENED",
          done ? "Task completed: " + task.getTitle() : "Task reopened: " + task.getTitle(),
          "Task status changed to " + (done ? "completed" : "open") + ".");
    }
    if (changed && done && task.getCreatedBy() != null && !task.getCreatedBy().equals(actorId)) {
      notificationService.notifyUser(
          task.getCreatedBy(),
          "Task completed",
          "The task '" + task.getTitle() + "' has been marked complete.",
          "task",
          "normal");
    }
    return saved;
  }
}