package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskComment;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.TaskCommentRepository;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.NoSuchElementException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/tasks/{taskId}/comments")
public class TaskCommentController {
  private final TaskRepository tasks;
  private final TaskCommentRepository comments;
  private final UserRepository users;
  private final ProjectService projects;
  private final RbacService rbac;
  private final NotificationService notifications;
  private final ProjectActivityService activity;

  public TaskCommentController(TaskRepository tasks, TaskCommentRepository comments,
      UserRepository users, ProjectService projects, RbacService rbac,
      NotificationService notifications, ProjectActivityService activity) {
    this.tasks = tasks;
    this.comments = comments;
    this.users = users;
    this.projects = projects;
    this.rbac = rbac;
    this.notifications = notifications;
    this.activity = activity;
  }

  @GetMapping
  public List<TaskComment> list(@PathVariable Integer taskId, Authentication auth) {
    TaskItem task = requireTask(taskId);
    requireTaskDiscussionAccess(task, auth);
    return comments.findByTaskIdOrderByCreatedAtAsc(taskId);
  }

  @PostMapping
  @Transactional
  public ResponseEntity<TaskComment> post(@PathVariable Integer taskId,
      @RequestBody Map<String, String> body, Authentication auth) {
    TaskItem task = requireTask(taskId);
    requireTaskDiscussionAccess(task, auth);
    String message = body == null || body.get("message") == null
        ? "" : body.get("message").trim();
    if (message.isEmpty() || message.length() > 4000) {
      throw new IllegalArgumentException("Comment must contain 1 to 4000 characters.");
    }

    String authorId = SecurityUtils.userId(auth);
    String authorRole = SecurityUtils.role(auth);
    User author = users.findById(authorId)
        .orElseThrow(() -> new NoSuchElementException("Author account not found"));

    TaskComment comment = new TaskComment();
    comment.setTaskId(taskId);
    comment.setAuthorId(authorId);
    comment.setAuthorName(author.getFullName());
    comment.setAuthorRole(authorRole);
    comment.setMessage(message);
    TaskComment saved = comments.save(comment);

    if (task.getProjectId() != null && !task.getProjectId().isBlank()) {
      activity.record(task.getProjectId(), authorId, "TASK_COMMENT_POSTED",
          "Task discussion updated", "A comment was posted on task '" + task.getTitle() + "'.");
    }

    notifyParticipant(task.getAssignedTo(), authorId, task, author);
    if (!Objects.equals(task.getAssignedTo(), task.getCreatedBy())) {
      notifyParticipant(task.getCreatedBy(), authorId, task, author);
    }
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  private TaskItem requireTask(Integer taskId) {
    if (taskId == null) throw new IllegalArgumentException("Task id is required");
    return tasks.findById(taskId)
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + taskId));
  }

  private void requireTaskDiscussionAccess(TaskItem task, Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    String projectId = task.getProjectId();
    if (projectId == null || projectId.isBlank()) {
      throw new IllegalArgumentException("Task discussions require the task to be linked to a project");
    }
    projects.requireProjectAccess(projectId, actorId, role);
    boolean manager = rbac.isAtLeast(role, "projectManager");
    boolean participant = actorId.equals(task.getAssignedTo())
        || actorId.equals(task.getCreatedBy());
    if (!manager && !participant) {
      throw new SecurityException("Only the assigned employee, task creator, or project manager can access this discussion");
    }
  }

  private void notifyParticipant(String userId, String authorId, TaskItem task, User author) {
    if (userId == null || userId.isBlank() || userId.equals(authorId)) return;
    notifications.notifyUser(userId, "New task comment",
        author.getFullName() + " commented on '" + task.getTitle() + "'.",
        "task", "normal");
  }
}
