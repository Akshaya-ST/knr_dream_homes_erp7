package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.ProjectAssignment;
import com.knrdreamhomes.erp.model.ProjectDocument;
import com.knrdreamhomes.erp.model.ProjectStage;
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

  public ProjectController(ProjectService projectService, RbacService rbac) {
    this.projectService = projectService;
    this.rbac = rbac;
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

  @GetMapping("/{id}/documents")
  public List<ProjectDocument> listDocuments(@PathVariable String id, Authentication auth) {
    projectService.requireProjectAccess(id, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return projectService.listDocuments(id);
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
