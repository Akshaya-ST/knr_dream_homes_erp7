package com.knrdreamhomes.erp.controller;

import java.util.List;
import java.time.LocalDate;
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
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.RbacService;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.ProjectActivityService;

@RestController
@RequestMapping("/api/tasks")
public class TaskController {

  private final TaskRepository tasks;
  private final RbacService rbac;
  private final AuditService audit;
  private final NotificationService notificationService;
  private final ProjectService projectService;
  private final ProjectActivityService projectActivity;

  public TaskController(TaskRepository tasks, RbacService rbac, AuditService audit,
      NotificationService notificationService, ProjectService projectService,
      ProjectActivityService projectActivity) {
    this.tasks = tasks;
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
    String projectId = task.getProjectId().trim();
    projectService.requireProjectAccess(projectId, actorId, actorRole);
    if (task.getAssignedTo() == null || task.getAssignedTo().isBlank()) {
      throw new IllegalArgumentException("A task assignee is required");
    }
    projectService.requireUserAssignedToProject(projectId, task.getAssignedTo().trim());
    task.setProjectId(projectId);
    task.setAssignedTo(task.getAssignedTo().trim());
    task.setCreatedBy(actorId);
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
    String previousAssignee = task.getAssignedTo();
    LocalDate previousDueDate = task.getDueDate();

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

    if (!assigneeChanged && !deadlineChanged) {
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
    if (deadlineChanged) {
      projectActivity.record(projectId, actorId, "TASK_DEADLINE_CHANGED",
          "Task deadline updated: " + saved.getTitle(),
          "Deadline changed from " + previousDueDate + " to " + saved.getDueDate() + ".");
      if (saved.getAssignedTo() != null) {
        notificationService.notifyUser(saved.getAssignedTo(), "Task deadline updated",
            "The deadline for '" + saved.getTitle() + "' is now "
                + (saved.getDueDate() == null ? "not set" : saved.getDueDate()) + ".",
            "task", "normal");
      }
    }
    audit.log(actorId, actorId, "taskUpdated",
        "Updated task " + saved.getId() + " (assignee/deadline)");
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
    if (done == null) {
      throw new IllegalArgumentException("done flag is required");
    }
    boolean changed = task.isDone() != done;
    task.setDone(done);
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