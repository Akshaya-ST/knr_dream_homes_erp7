package com.knrdreamhomes.erp.controller;

import java.util.List;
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

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
@RequestMapping("/api/tasks")
public class TaskController {

  private final TaskRepository tasks;
  private final RbacService rbac;
  private final AuditService audit;

  public TaskController(TaskRepository tasks, RbacService rbac, AuditService audit) {
    this.tasks = tasks;
    this.rbac = rbac;
    this.audit = audit;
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
  public ResponseEntity<TaskItem> create(@RequestBody TaskItem task, Authentication auth) {
    if ("client".equals(SecurityUtils.role(auth))) {
      throw new SecurityException("Clients cannot create tasks");
    }
    String actorId = SecurityUtils.userId(auth);
    if (task.getTitle() == null || task.getTitle().isBlank()) {
      throw new IllegalArgumentException("Task title is required");
    }
    task.setCreatedBy(actorId);
    TaskItem saved = tasks.save(task);
    audit.log(actorId, actorId, "workAssigned", "Created task: " + saved.getTitle());
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @PatchMapping("/{id}/done")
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
    task.setDone(done);
    return tasks.save(task);
  }
}