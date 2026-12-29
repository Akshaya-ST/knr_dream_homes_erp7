package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.ProjectResourceAllocation;
import com.knrdreamhomes.erp.model.ProjectRisk;
import com.knrdreamhomes.erp.service.ProjectGovernanceService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/projects/{projectId}")
public class ProjectGovernanceController {
  private final ProjectGovernanceService governance;
  private final ProjectService projects;
  private final RbacService rbac;

  public ProjectGovernanceController(ProjectGovernanceService governance, ProjectService projects, RbacService rbac) {
    this.governance = governance;
    this.projects = projects;
    this.rbac = rbac;
  }

  private void requireView(String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
  }

  private void requireEdit(String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
  }

  @GetMapping("/resource-allocations")
  public List<ProjectResourceAllocation> listAllocations(@PathVariable String projectId, Authentication auth) {
    requireView(projectId, auth);
    return governance.listAllocations(projectId);
  }

  @PostMapping("/resource-allocations")
  public ResponseEntity<ProjectResourceAllocation> createAllocation(@PathVariable String projectId,
      @RequestBody ProjectResourceAllocation allocation, Authentication auth) {
    requireEdit(projectId, auth);
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(governance.saveAllocation(projectId, allocation, SecurityUtils.userId(auth)));
  }

  @PutMapping("/resource-allocations/{allocationId}")
  public ProjectResourceAllocation updateAllocation(@PathVariable String projectId,
      @PathVariable Long allocationId, @RequestBody ProjectResourceAllocation allocation, Authentication auth) {
    requireEdit(projectId, auth);
    return governance.updateAllocation(projectId, allocationId, allocation, SecurityUtils.userId(auth));
  }

  @DeleteMapping("/resource-allocations/{allocationId}")
  public ResponseEntity<Void> deleteAllocation(@PathVariable String projectId,
      @PathVariable Long allocationId, Authentication auth) {
    requireEdit(projectId, auth);
    governance.deleteAllocation(projectId, allocationId, SecurityUtils.userId(auth));
    return ResponseEntity.noContent().build();
  }

  @GetMapping("/risks")
  public List<ProjectRisk> listRisks(@PathVariable String projectId, Authentication auth) {
    requireView(projectId, auth);
    return governance.listRisks(projectId);
  }

  @PostMapping("/risks")
  public ResponseEntity<ProjectRisk> createRisk(@PathVariable String projectId,
      @RequestBody ProjectRisk risk, Authentication auth) {
    requireEdit(projectId, auth);
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(governance.createRisk(projectId, risk, SecurityUtils.userId(auth)));
  }

  @PutMapping("/risks/{riskId}")
  public ProjectRisk updateRisk(@PathVariable String projectId, @PathVariable Long riskId,
      @RequestBody ProjectRisk risk, Authentication auth) {
    requireEdit(projectId, auth);
    return governance.updateRisk(projectId, riskId, risk, SecurityUtils.userId(auth));
  }

  @DeleteMapping("/risks/{riskId}")
  public ResponseEntity<Void> deleteRisk(@PathVariable String projectId, @PathVariable Long riskId, Authentication auth) {
    requireEdit(projectId, auth);
    governance.deleteRisk(projectId, riskId, SecurityUtils.userId(auth));
    return ResponseEntity.noContent().build();
  }
}
