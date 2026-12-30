package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.ProjectDocumentApproval;
import com.knrdreamhomes.erp.service.ProjectDocumentApprovalService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/projects/{projectId}/documents/{documentId}/approvals")
public class ProjectDocumentApprovalController {
  private final ProjectDocumentApprovalService service;
  private final ProjectService projects;
  private final RbacService rbac;

  public ProjectDocumentApprovalController(ProjectDocumentApprovalService service,
      ProjectService projects, RbacService rbac) {
    this.service = service;
    this.projects = projects;
    this.rbac = rbac;
  }

  private void requireAccess(String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
  }

  @GetMapping
  public List<ProjectDocumentApproval> history(@PathVariable String projectId,
      @PathVariable Integer documentId, Authentication auth) {
    requireAccess(projectId, auth);
    return service.history(projectId, documentId);
  }

  @PostMapping
  public ResponseEntity<ProjectDocumentApproval> submit(@PathVariable String projectId,
      @PathVariable Integer documentId, Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (!java.util.Set.of("projectManager", "siteEngineer", "managingDirector").contains(role)) {
      throw new SecurityException("This role cannot submit project documents for approval.");
    }
    rbac.requirePermission(role, "site", "create");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), role);
    return ResponseEntity.status(HttpStatus.CREATED).body(
        service.submit(projectId, documentId, SecurityUtils.userId(auth)));
  }

  @PatchMapping("/{approvalId}")
  public ProjectDocumentApproval review(@PathVariable String projectId,
      @PathVariable Integer documentId, @PathVariable Long approvalId,
      @RequestBody Map<String, String> body, Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (!java.util.Set.of("projectManager", "managingDirector").contains(role)) {
      throw new SecurityException("Only project managers and managing directors can review documents.");
    }
    rbac.requirePermission(role, "projects", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), role);
    return service.review(projectId, documentId, approvalId, body.get("decision"),
        body.get("remarks"), SecurityUtils.userId(auth));
  }
}