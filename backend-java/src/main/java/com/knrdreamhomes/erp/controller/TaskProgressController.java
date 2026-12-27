package com.knrdreamhomes.erp.controller;

import java.time.LocalDateTime;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.model.TaskProgressUpdate;
import com.knrdreamhomes.erp.repository.TaskProgressRepository;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
@RequestMapping("/api/tasks/{taskId}/progress")
public class TaskProgressController {
  private final TaskRepository tasks;
  private final TaskProgressRepository updates;
  private final ProjectService projects;
  private final RbacService rbac;
  private final AuditService audit;
  private final ProjectActivityService activity;
  private final NotificationService notifications;

  public TaskProgressController(TaskRepository tasks, TaskProgressRepository updates,
      ProjectService projects, RbacService rbac, AuditService audit,
      ProjectActivityService activity, NotificationService notifications) {
    this.tasks = tasks;
    this.updates = updates;
    this.projects = projects;
    this.rbac = rbac;
    this.audit = audit;
    this.activity = activity;
    this.notifications = notifications;
  }

  @GetMapping
  public Map<String, Object> list(@PathVariable Integer taskId, Authentication auth) {
    TaskItem task = requireTask(taskId);
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    requireTaskAccess(task, actorId, role);
    return Map.of("items", updates.findTop100ByTaskIdOrderByCreatedAtDesc(taskId));
  }

  @PostMapping
  @Transactional
  public ResponseEntity<TaskItem> update(@PathVariable Integer taskId,
      @RequestBody Map<String, Object> body, Authentication auth) {
    TaskItem task = requireTask(taskId);
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    if (!Objects.equals(actorId, task.getAssignedTo())) {
      throw new SecurityException("Only the assigned employee can update task progress");
    }
    requireProject(task, actorId, role);
    if (task.isDone() || "PENDING_REVIEW".equals(task.getApprovalStatus())) {
      throw new IllegalArgumentException("Progress cannot be changed after submission for review");
    }
    Object raw = body.get("progressPercent");
    if (!(raw instanceof Number)) throw new IllegalArgumentException("progressPercent is required");
    int percent = ((Number) raw).intValue();
    if (percent < 0 || percent > 99) {
      throw new IllegalArgumentException("Progress must be between 0 and 99. Submit the task for review at 100%");
    }
    String note = body.get("note") == null ? "" : body.get("note").toString().trim();
    if (note.length() > 500) throw new IllegalArgumentException("Progress note must be 500 characters or fewer");

    TaskProgressUpdate update = new TaskProgressUpdate();
    update.setTaskId(taskId);
    update.setAuthorId(actorId);
    update.setProgressPercent(percent);
    update.setNote(note.isBlank() ? null : note);
    update.setCreatedAt(LocalDateTime.now());
    updates.save(update);

    task.setProgressPercent(percent);
    task.setProgressUpdatedAt(update.getCreatedAt());
    TaskItem saved = tasks.save(task);
    activity.record(task.getProjectId(), actorId, "TASK_PROGRESS_UPDATED",
        "Task progress updated: " + task.getTitle(), "Progress changed to " + percent + "%.");
    audit.log(actorId, actorId, "taskProgressUpdated",
        "Updated progress for task " + taskId + " to " + percent + "%");
    if (task.getCreatedBy() != null && !task.getCreatedBy().equals(actorId)) {
      notifications.notifyUser(task.getCreatedBy(), "Task progress updated",
          "Progress for '" + task.getTitle() + "' is now " + percent + "%.", "task", "normal");
    }
    return ResponseEntity.ok(saved);
  }

  private TaskItem requireTask(Integer taskId) {
    return tasks.findById(Objects.requireNonNull(taskId, "Task id is required"))
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + taskId));
  }

  private void requireTaskAccess(TaskItem task, String actorId, String role) {
    if (!Objects.equals(actorId, task.getAssignedTo()) && !rbac.isAtLeast(role, "projectManager")) {
      throw new SecurityException("You are not authorized to view this task's progress");
    }
    requireProject(task, actorId, role);
  }

  private void requireProject(TaskItem task, String actorId, String role) {
    if (task.getProjectId() == null || task.getProjectId().isBlank()) {
      throw new IllegalArgumentException("Task progress requires a task linked to a project");
    }
    projects.requireProjectAccess(task.getProjectId(), actorId, role);
  }
}
