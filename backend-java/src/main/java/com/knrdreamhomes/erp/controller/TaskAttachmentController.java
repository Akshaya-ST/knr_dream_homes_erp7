package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskAttachment;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.TaskAttachmentRepository;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.ProjectDocumentStorageService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.io.IOException;
import java.util.List;
import java.util.Objects;
import java.util.NoSuchElementException;
import org.springframework.core.io.Resource;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/tasks/{taskId}/attachments")
public class TaskAttachmentController {
  private final TaskRepository tasks;
  private final TaskAttachmentRepository attachments;
  private final UserRepository users;
  private final ProjectService projects;
  private final RbacService rbac;
  private final ProjectDocumentStorageService storage;
  private final NotificationService notifications;
  private final ProjectActivityService activity;

  public TaskAttachmentController(TaskRepository tasks, TaskAttachmentRepository attachments,
      UserRepository users, ProjectService projects, RbacService rbac,
      ProjectDocumentStorageService storage, NotificationService notifications,
      ProjectActivityService activity) {
    this.tasks = tasks;
    this.attachments = attachments;
    this.users = users;
    this.projects = projects;
    this.rbac = rbac;
    this.storage = storage;
    this.notifications = notifications;
    this.activity = activity;
  }

  @GetMapping
  public List<TaskAttachment> list(@PathVariable Integer taskId, Authentication auth) {
    TaskItem task = requireTask(taskId);
    requireTaskAccess(task, auth);
    return attachments.findByTaskIdOrderByUploadedAtDesc(taskId);
  }

  @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  public ResponseEntity<TaskAttachment> upload(@PathVariable Integer taskId,
      @RequestParam("file") MultipartFile file, Authentication auth) throws IOException {
    TaskItem task = requireTask(taskId);
    requireTaskAccess(task, auth);
    String actorId = SecurityUtils.userId(auth);
    User actor = users.findById(actorId)
        .orElseThrow(() -> new NoSuchElementException("Uploader account not found"));

    ProjectDocumentStorageService.StoredDocument stored =
        storage.storeTask(task.getProjectId(), taskId, file);

    TaskAttachment attachment = new TaskAttachment();
    attachment.setTaskId(taskId);
    attachment.setProjectId(task.getProjectId());
    attachment.setFileName(stored.originalName());
    attachment.setStorageKey(stored.storageKey());
    attachment.setUploadedBy(actorId);
    attachment.setUploadedByName(actor.getFullName());
    TaskAttachment saved = attachments.save(attachment);

    activity.record(task.getProjectId(), actorId, "TASK_ATTACHMENT_UPLOADED",
        "Task evidence uploaded", "An attachment was uploaded for task '" + task.getTitle() + "'.");
    notifyParticipant(task.getAssignedTo(), actorId, task, actor);
    if (!Objects.equals(task.getCreatedBy(), task.getAssignedTo())) {
      notifyParticipant(task.getCreatedBy(), actorId, task, actor);
    }
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @GetMapping("/{attachmentId}/download")
  public ResponseEntity<Resource> download(@PathVariable Integer taskId,
      @PathVariable Integer attachmentId, Authentication auth) throws IOException {
    TaskItem task = requireTask(taskId);
    requireTaskAccess(task, auth);
    TaskAttachment attachment = attachments.findByIdAndTaskId(attachmentId, taskId)
        .orElseThrow(() -> new NoSuchElementException("Task attachment not found"));
    if (!task.getProjectId().equals(attachment.getProjectId())) {
      throw new SecurityException("Attachment project does not match the task project");
    }
    Resource resource = storage.loadTask(task.getProjectId(), taskId, attachment.getStorageKey());
    MediaType type = MediaType.parseMediaType(storage.contentType(attachment.getStorageKey()));
    return ResponseEntity.ok()
        .contentType(type)
        .header(HttpHeaders.CONTENT_DISPOSITION,
            ContentDisposition.attachment().filename(attachment.getFileName()).build().toString())
        .header(HttpHeaders.CACHE_CONTROL, "no-store")
        .body(resource);
  }

  private TaskItem requireTask(Integer taskId) {
    if (taskId == null) throw new IllegalArgumentException("Task id is required");
    return tasks.findById(taskId)
        .orElseThrow(() -> new NoSuchElementException("Task not found: " + taskId));
  }

  private void requireTaskAccess(TaskItem task, Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    String role = SecurityUtils.role(auth);
    String projectId = task.getProjectId();
    if (projectId == null || projectId.isBlank()) {
      throw new IllegalArgumentException("Task attachments require the task to be linked to a project");
    }
    projects.requireProjectAccess(projectId, actorId, role);
    boolean manager = rbac.isAtLeast(role, "projectManager");
    boolean participant = actorId.equals(task.getAssignedTo())
        || actorId.equals(task.getCreatedBy());
    if (!manager && !participant) {
      throw new SecurityException("Only the assigned employee, task creator, or project manager can access task attachments");
    }
  }

  private void notifyParticipant(String userId, String actorId, TaskItem task, User actor) {
    if (userId == null || userId.isBlank() || userId.equals(actorId)) return;
    notifications.notifyUser(userId, "New task attachment",
        actor.getFullName() + " uploaded evidence for '" + task.getTitle() + "'.",
        "task", "normal");
  }
}
