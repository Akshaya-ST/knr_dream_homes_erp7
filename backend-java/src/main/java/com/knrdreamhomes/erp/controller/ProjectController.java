package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.ProjectAssignment;
import com.knrdreamhomes.erp.model.ProjectDocument;
import com.knrdreamhomes.erp.model.ProjectStage;
import com.knrdreamhomes.erp.model.ProjectMessage;
import com.knrdreamhomes.erp.service.ProjectDocumentStorageService;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ContentDisposition;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/projects")
public class ProjectController {

  private final ProjectService projectService;
  private final RbacService rbac;
  private final ProjectDocumentStorageService documentStorage;

  public ProjectController(ProjectService projectService, RbacService rbac,
      ProjectDocumentStorageService documentStorage) {
    this.projectService = projectService;
    this.rbac = rbac;
    this.documentStorage = documentStorage;
  }

  @GetMapping
  public List<Project> listAll(Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (java.util.Set.of("employee", "trainee", "siteEngineer", "client").contains(role)) {
      return projectService.listForUser(SecurityUtils.userId(auth));
    }
    return projectService.listAll();
  }

  @GetMapping("/mine")
  public List<Project> listMine(Authentication auth) {
    return projectService.listForUser(SecurityUtils.userId(auth));
  }

  @GetMapping("/{id}")
  public Project getById(@PathVariable String id, Authentication auth) {
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.getById(id);
  }

  @PostMapping
  public ResponseEntity<Project> create(@RequestBody Project project, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "create");
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(projectService.create(project, SecurityUtils.userId(auth)));
  }

  @PutMapping("/{id}")
  public Project update(@PathVariable String id, @RequestBody Project patch, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    return projectService.update(id, patch, SecurityUtils.userId(auth));
  }

  @GetMapping("/{id}/stages")
  public List<ProjectStage> listStages(@PathVariable String id, Authentication auth) {
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listStages(id);
  }

  @PutMapping("/{id}/stages/{stageNumber}")
  public ProjectStage updateStage(
      @PathVariable String id,
      @PathVariable int stageNumber,
      @RequestBody ProjectStage patch,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "edit");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.updateStage(id, stageNumber, patch, SecurityUtils.userId(auth));
  }

  private void requireProjectPortalRole(Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (!java.util.Set.of("client", "projectManager", "siteEngineer",
        "managingDirector", "employee", "trainee").contains(role)) {
      throw new SecurityException("This account cannot access client project documents or messages");
    }
  }

  @GetMapping("/{id}/documents")
  public List<ProjectDocument> listDocuments(@PathVariable String id, Authentication auth) {
    requireProjectPortalRole(auth);
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listDocuments(id);
  }

  @PostMapping(value = "/{id}/documents/upload",
      consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  public ResponseEntity<ProjectDocument> uploadDocument(
      @PathVariable String id,
      @RequestParam("file") MultipartFile file,
      @RequestParam(defaultValue = "General") String category,
      @RequestParam(required = false) String stageTag,
      @RequestParam(required = false) Integer previousDocumentId,
      Authentication auth) throws IOException {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    projectService.getById(id);
    if (category == null || category.isBlank() || category.length() > 120) {
      throw new IllegalArgumentException("Document category must contain 1 to 120 characters.");
    }
    if (stageTag != null && stageTag.length() > 80) {
      throw new IllegalArgumentException("Stage tag must be 80 characters or fewer.");
    }
    ProjectDocumentStorageService.StoredDocument stored = documentStorage.store(id, file);
    ProjectDocument document = new ProjectDocument();
    document.setCategory(category);
    document.setFileName(stored.originalName());
    document.setFileUrl(stored.storageKey());
    document.setStageTag(stageTag);
    ProjectDocument saved = previousDocumentId == null
        ? projectService.addDocument(id, document, SecurityUtils.userId(auth))
        : projectService.addDocumentVersion(id, previousDocumentId, document, SecurityUtils.userId(auth));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @GetMapping("/{id}/documents/{documentId}/versions")
  public List<ProjectDocument> listDocumentVersions(
      @PathVariable String id, @PathVariable Integer documentId, Authentication auth) {
    requireProjectPortalRole(auth);
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listDocumentVersions(id, documentId);
  }

  @GetMapping("/{id}/documents/{documentId}/download")
  public ResponseEntity<Resource> downloadDocument(
      @PathVariable String id, @PathVariable Integer documentId, Authentication auth)
      throws IOException {
    requireProjectPortalRole(auth);
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    ProjectDocument document = projectService.getDocument(id, documentId);
    Resource resource = documentStorage.load(id, document.getFileUrl());
    MediaType type = MediaType.parseMediaType(documentStorage.contentType(document.getFileUrl()));
    return ResponseEntity.ok()
        .contentType(type)
        .header(HttpHeaders.CONTENT_DISPOSITION,
            ContentDisposition.attachment().filename(document.getFileName()).build().toString())
        .header(HttpHeaders.CACHE_CONTROL, "no-store")
        .body(resource);
  }

  @GetMapping("/{id}/activity")
  public List<com.knrdreamhomes.erp.model.ProjectActivity> listActivity(
      @PathVariable String id, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listActivity(id);
  }

  @GetMapping("/{id}/messages")
  public List<ProjectMessage> listMessages(@PathVariable String id, Authentication auth) {
    requireProjectPortalRole(auth);
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listMessages(id);
  }

  @PostMapping("/{id}/messages")
  public ResponseEntity<ProjectMessage> addMessage(
      @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
    requireProjectPortalRole(auth);
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    ProjectMessage saved = projectService.addMessage(
        id, body.get("message"), SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  @PostMapping("/{id}/documents")
  public ResponseEntity<ProjectDocument> addDocument(
      @PathVariable String id,
      @RequestBody ProjectDocument doc,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(projectService.addDocument(id, doc, SecurityUtils.userId(auth)));
  }

  @GetMapping("/{id}/assignments")
  public List<ProjectAssignment> listAssignments(@PathVariable String id, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listAssignments(id);
  }

  @DeleteMapping("/{id}/assignments/{userId}")
  public ResponseEntity<Void> removeUserAssignment(
      @PathVariable String id,
      @PathVariable String userId,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    projectService.removeUserAssignment(id, userId, SecurityUtils.userId(auth));
    return ResponseEntity.noContent().build();
  }

  @PostMapping("/{id}/assignments")
  public ResponseEntity<ProjectAssignment> assignUser(
      @PathVariable String id,
      @RequestBody Map<String, String> body,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    String userId = body.get("userId");
    if (userId == null || userId.isBlank()) {
      throw new IllegalArgumentException("userId is required");
    }
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(projectService.assignUser(id, userId.trim(), SecurityUtils.userId(auth)));
  }
}
