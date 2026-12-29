package com.knrdreamhomes.erp.controller;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.model.TaskWorklog;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.repository.EmployeeTimesheetRepository;
import com.knrdreamhomes.erp.repository.TaskWorklogRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
@RequestMapping("/api")
public class TaskWorklogController {
  private final TaskRepository tasks;
  private final EmployeeTimesheetRepository timesheets;
  private final TaskWorklogRepository worklogs;
  private final UserRepository users;
  private final ProjectService projects;
  private final RbacService rbac;
  private final AuditService audit;
  private final ProjectActivityService activity;
  private final NotificationService notifications;

  public TaskWorklogController(TaskRepository tasks, TaskWorklogRepository worklogs,
      UserRepository users, ProjectService projects, RbacService rbac,
      AuditService audit, ProjectActivityService activity,
      NotificationService notifications, EmployeeTimesheetRepository timesheets) {
    this.tasks = tasks;
    this.timesheets = timesheets;
    this.worklogs = worklogs;
    this.users = users;
    this.projects = projects;
    this.rbac = rbac;
    this.audit = audit;
    this.activity = activity;
    this.notifications = notifications;
  }

  @GetMapping("/tasks/{taskId}/worklogs")
  public Map<String, Object> listTaskWorklogs(@PathVariable Integer taskId,
      Authentication auth) {
    TaskItem task = requireTask(taskId);
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    requireTaskAccess(task, actorId, role);
    List<TaskWorklog> items = worklogs.findByTaskIdOrderByWorkDateDescCreatedAtDesc(taskId);
    return Map.of("items", items, "totalHours", totalHours(items));
  }

  @PostMapping("/tasks/{taskId}/worklogs")
  @Transactional
  public ResponseEntity<TaskWorklog> createTaskWorklog(@PathVariable Integer taskId,
      @RequestBody Map<String, Object> body, Authentication auth) {
    TaskItem task = requireTask(taskId);
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    if (!Objects.equals(actorId, task.getAssignedTo())) {
      throw new SecurityException("Only the employee assigned to this task can record work time");
    }
    requireProject(task, actorId, role);
    if (task.isDone() || "PENDING_REVIEW".equals(task.getApprovalStatus())) {
      throw new IllegalArgumentException("Work time cannot be added after the task is submitted for review or approved");
    }

    LocalDate workDate;
    try {
      workDate = LocalDate.parse(Objects.toString(body.get("workDate"), ""));
    } catch (RuntimeException ex) {
      throw new IllegalArgumentException("A valid workDate in YYYY-MM-DD format is required");
    }
    if (timesheets.isWorkDateLocked(task.getProjectId(), actorId, workDate)) {
      throw new IllegalArgumentException("This work date belongs to a submitted or approved timesheet and is locked.");
    }
    if (workDate.isAfter(LocalDate.now())) {
      throw new IllegalArgumentException("Work date cannot be in the future");
    }

    BigDecimal hours;
    try {
      hours = new BigDecimal(Objects.toString(body.get("hours"), ""));
    } catch (NumberFormatException ex) {
      throw new IllegalArgumentException("A valid number of hours is required");
    }
    if (hours.stripTrailingZeros().scale() > 2) {
      throw new IllegalArgumentException("Hours can have at most 2 decimal places");
    }
    if (hours.compareTo(BigDecimal.ZERO) <= 0 || hours.compareTo(new BigDecimal("24.00")) > 0) {
      throw new IllegalArgumentException("Hours must be greater than 0 and no more than 24 per entry");
    }

    BigDecimal alreadyLogged = worklogs.sumHoursForUserAndDate(actorId, workDate);
    if (alreadyLogged == null) alreadyLogged = BigDecimal.ZERO;
    if (alreadyLogged.add(hours).compareTo(new BigDecimal("24.00")) > 0) {
      throw new IllegalArgumentException("Total work logged for one employee cannot exceed 24 hours per day");
    }

    String description = Objects.toString(body.get("description"), "").trim();
    if (description.length() > 1000) {
      throw new IllegalArgumentException("Work description must be 1000 characters or fewer");
    }
    User employee = users.findById(actorId)
        .orElseThrow(() -> new NoSuchElementException("Employee account not found"));

    TaskWorklog record = new TaskWorklog();
    record.setTaskId(taskId);
    record.setProjectId(task.getProjectId());
    record.setUserId(actorId);
    record.setEmployeeName(employee.getFullName());
    record.setTaskTitle(task.getTitle());
    record.setWorkDate(workDate);
    record.setHours(hours.setScale(2, RoundingMode.HALF_UP));
    record.setDescription(description.isBlank() ? null : description);
    record.setCreatedAt(LocalDateTime.now());
    TaskWorklog saved = worklogs.save(record);

    activity.record(task.getProjectId(), actorId, "TASK_WORKLOG_RECORDED",
        "Work time recorded: " + task.getTitle(),
        employee.getFullName() + " recorded " + saved.getHours() + " hours for " + workDate + ".");
    audit.log(actorId, employee.getFullName(), "taskWorklogRecorded",
        "Recorded " + saved.getHours() + " hours for task " + taskId + " on " + workDate);
    if (task.getCreatedBy() != null && !task.getCreatedBy().equals(actorId)) {
      notifications.notifyUser(task.getCreatedBy(), "Task worklog recorded",
          employee.getFullName() + " recorded " + saved.getHours() + " hours for '" + task.getTitle() + "'.",
          "task", "normal");
    }
    notifications.notifyRole("projectManager", "Employee worklog recorded",
        employee.getFullName() + " recorded " + saved.getHours() + " hours for '" + task.getTitle() + "'.",
        "task", "normal");
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @GetMapping("/worklogs/me")
  public Map<String, Object> myWorklogs(Authentication auth,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
    LocalDate end = to == null ? LocalDate.now() : to;
    LocalDate start = from == null ? end.withDayOfMonth(1) : from;
    validateRange(start, end);
    List<TaskWorklog> items = worklogs.findByUserIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
        SecurityUtils.userId(auth), start, end);
    return Map.of("items", items, "totalHours", totalHours(items), "from", start, "to", end);
  }

  @GetMapping("/projects/{projectId}/worklogs/report")
  public Map<String, Object> projectWorklogReport(@PathVariable String projectId,
      Authentication auth,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    if (!rbac.isAtLeast(role, "projectManager")) {
      throw new SecurityException("Only Project Manager-level users can view project worklog reports");
    }
    projects.requireProjectAccess(projectId, actorId, role);
    LocalDate end = to == null ? LocalDate.now() : to;
    LocalDate start = from == null ? end.withDayOfMonth(1) : from;
    validateRange(start, end);
    List<TaskWorklog> items = worklogs.findByProjectIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
        projectId, start, end);

    Map<String, BigDecimal> byEmployee = new LinkedHashMap<>();
    Map<String, BigDecimal> byTask = new LinkedHashMap<>();
    for (TaskWorklog item : items) {
      byEmployee.merge(item.getEmployeeName(), item.getHours(), BigDecimal::add);
      byTask.merge(item.getTaskTitle(), item.getHours(), BigDecimal::add);
    }
    return Map.of("items", items, "totalHours", totalHours(items),
        "byEmployee", byEmployee, "byTask", byTask, "from", start, "to", end);
  }

  private TaskItem requireTask(Integer taskId) {
    return tasks.findById(Objects.requireNonNull(taskId, "Task id is required"))
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + taskId));
  }

  private void requireTaskAccess(TaskItem task, String actorId, String role) {
    if (!Objects.equals(actorId, task.getAssignedTo())
        && !Objects.equals(actorId, task.getCreatedBy())
        && !rbac.isAtLeast(role, "projectManager")) {
      throw new SecurityException("You are not authorized to view these worklogs");
    }
    requireProject(task, actorId, role);
  }

  private void requireProject(TaskItem task, String actorId, String role) {
    if (task.getProjectId() == null || task.getProjectId().isBlank()) {
      throw new IllegalArgumentException("Worklogs require the task to be linked to a project");
    }
    projects.requireProjectAccess(task.getProjectId(), actorId, role);
  }

  private void validateRange(LocalDate from, LocalDate to) {
    if (from.isAfter(to)) throw new IllegalArgumentException("Start date cannot be after end date");
    if (from.plusDays(366).isBefore(to)) {
      throw new IllegalArgumentException("Worklog reports are limited to a 1-year date range");
    }
  }

  private BigDecimal totalHours(List<TaskWorklog> items) {
    return items.stream().map(TaskWorklog::getHours)
        .reduce(BigDecimal.ZERO, BigDecimal::add)
        .setScale(2, RoundingMode.HALF_UP);
  }
}
