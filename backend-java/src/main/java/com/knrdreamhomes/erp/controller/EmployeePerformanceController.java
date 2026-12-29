package com.knrdreamhomes.erp.controller;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.model.TaskProgressUpdate;
import com.knrdreamhomes.erp.model.TaskWorklog;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.TaskProgressRepository;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.repository.TaskWorklogRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
@RequestMapping("/api/performance")
public class EmployeePerformanceController {
  private static final Set<String> STAFF_ROLES = Set.of("employee", "trainee", "siteEngineer");
  private final TaskRepository tasks;
  private final UserRepository users;
  private final TaskWorklogRepository worklogs;
  private final TaskProgressRepository progress;
  private final RbacService rbac;

  public EmployeePerformanceController(TaskRepository tasks, UserRepository users,
      TaskWorklogRepository worklogs, TaskProgressRepository progress, RbacService rbac) {
    this.tasks = tasks;
    this.users = users;
    this.worklogs = worklogs;
    this.progress = progress;
    this.rbac = rbac;
  }

  @GetMapping("/me")
  public Map<String, Object> myPerformance(Authentication auth,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
    String userId = SecurityUtils.userId(auth);
    LocalDate end = to == null ? LocalDate.now() : to;
    LocalDate start = from == null ? end.withDayOfMonth(1) : from;
    validateRange(start, end);
    User user = users.findById(userId)
        .orElseThrow(() -> new java.util.NoSuchElementException("Employee account not found"));
    List<TaskItem> assigned = tasks.findByAssignedToOrderByDueDateAsc(userId);
    List<TaskWorklog> entries = worklogs.findByUserIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
        userId, start, end);
    List<TaskProgressUpdate> updates = progress.findTop50ByAuthorIdOrderByCreatedAtDesc(userId);
    return Map.of("employee", buildSummary(user, assigned, entries, updates, start, end),
        "from", start, "to", end);
  }

  @GetMapping("/employees")
  public Map<String, Object> employeePerformance(Authentication auth,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
    String role = SecurityUtils.role(auth);
    if (!rbac.isAtLeast(role, "projectManager")) {
      throw new SecurityException("Only Project Manager-level users can view employee performance");
    }
    LocalDate end = to == null ? LocalDate.now() : to;
    LocalDate start = from == null ? end.withDayOfMonth(1) : from;
    validateRange(start, end);

    List<User> staff = users.findByActiveTrueOrderByFullNameAsc().stream()
        .filter(user -> STAFF_ROLES.contains(user.getRole()))
        .toList();
    Set<String> staffIds = staff.stream().map(User::getId).collect(Collectors.toSet());
    List<TaskItem> allTasks = tasks.findAll().stream()
        .filter(task -> task.getAssignedTo() != null && staffIds.contains(task.getAssignedTo()))
        .toList();
    List<TaskWorklog> allWorklogs =
        worklogs.findByWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(start, end).stream()
            .filter(entry -> staffIds.contains(entry.getUserId()))
            .toList();
    Map<String, List<TaskItem>> tasksByEmployee = allTasks.stream()
        .collect(Collectors.groupingBy(TaskItem::getAssignedTo));
    Map<String, List<TaskWorklog>> worklogsByEmployee = allWorklogs.stream()
        .collect(Collectors.groupingBy(TaskWorklog::getUserId));

    List<Map<String, Object>> summaries = new ArrayList<>();
    for (User user : staff) {
      summaries.add(buildSummary(user,
          tasksByEmployee.getOrDefault(user.getId(), List.of()),
          worklogsByEmployee.getOrDefault(user.getId(), List.of()),
          progress.findTop50ByAuthorIdOrderByCreatedAtDesc(user.getId()), start, end));
    }
    summaries.sort(Comparator.comparing(
        row -> Objects.toString(row.get("employeeName"), ""),
        String.CASE_INSENSITIVE_ORDER));
    BigDecimal totalHours = allWorklogs.stream().map(TaskWorklog::getHours)
        .reduce(BigDecimal.ZERO, BigDecimal::add).setScale(2, RoundingMode.HALF_UP);
    long completed = allTasks.stream().filter(TaskItem::isDone).count();
    long pending = allTasks.stream().filter(t -> !t.isDone()).count();
    return Map.of("employees", summaries, "employeeCount", summaries.size(),
        "totalHours", totalHours, "completedTasks", completed, "pendingTasks", pending,
        "from", start, "to", end);
  }

  private Map<String, Object> buildSummary(User user, List<TaskItem> assigned,
      List<TaskWorklog> entries, List<TaskProgressUpdate> updates,
      LocalDate from, LocalDate to) {
    LocalDate today = LocalDate.now();
    long completed = assigned.stream().filter(TaskItem::isDone).count();
    long pending = assigned.stream().filter(t -> !t.isDone()).count();
    long overdue = assigned.stream().filter(t -> !t.isDone() && t.getDueDate() != null
        && t.getDueDate().isBefore(today)).count();
    long awaitingReview = assigned.stream()
        .filter(t -> "PENDING_REVIEW".equals(t.getApprovalStatus())).count();
    double averageProgress = assigned.isEmpty() ? 0.0
        : assigned.stream().mapToInt(TaskItem::getProgressPercent).average().orElse(0.0);
    BigDecimal hours = entries.stream().map(TaskWorklog::getHours)
        .reduce(BigDecimal.ZERO, BigDecimal::add).setScale(2, RoundingMode.HALF_UP);

    List<Map<String, Object>> taskRows = assigned.stream()
        .sorted(Comparator.comparing(TaskItem::getDueDate,
            Comparator.nullsLast(Comparator.naturalOrder())))
        .map(task -> {
          Map<String, Object> row = new LinkedHashMap<>();
          row.put("taskId", task.getId());
          row.put("taskTitle", task.getTitle());
          row.put("projectId", task.getProjectId());
          row.put("dueDate", task.getDueDate());
          row.put("done", task.isDone());
          row.put("approvalStatus", task.getApprovalStatus());
          row.put("progressPercent", task.getProgressPercent());
          row.put("overdue", !task.isDone() && task.getDueDate() != null
              && task.getDueDate().isBefore(today));
          return row;
        }).toList();

    List<Map<String, Object>> recentProgress = updates.stream().limit(10).map(update -> {
      Map<String, Object> row = new LinkedHashMap<>();
      row.put("taskId", update.getTaskId());
      row.put("progressPercent", update.getProgressPercent());
      row.put("note", update.getNote());
      row.put("createdAt", update.getCreatedAt());
      return row;
    }).toList();

    Map<String, Object> summary = new LinkedHashMap<>();
    summary.put("employeeId", user.getId());
    summary.put("employeeName", user.getFullName());
    summary.put("employeeCode", user.getEmployeeCode());
    summary.put("role", user.getRole());
    summary.put("department", user.getDepartment());
    summary.put("designation", user.getDesignation());
    summary.put("totalTasks", assigned.size());
    summary.put("completedTasks", completed);
    summary.put("pendingTasks", pending);
    summary.put("overdueTasks", overdue);
    summary.put("awaitingReviewTasks", awaitingReview);
    summary.put("averageProgress", BigDecimal.valueOf(averageProgress).setScale(1, RoundingMode.HALF_UP));
    summary.put("loggedHours", hours);
    summary.put("tasks", taskRows);
    summary.put("recentProgressUpdates", recentProgress);
    summary.put("from", from);
    summary.put("to", to);
    return summary;
  }

  private void validateRange(LocalDate from, LocalDate to) {
    if (from.isAfter(to)) throw new IllegalArgumentException("Start date cannot be after end date");
    if (from.plusDays(366).isBefore(to)) {
      throw new IllegalArgumentException("Performance reports are limited to a 1-year date range");
    }
  }
}
