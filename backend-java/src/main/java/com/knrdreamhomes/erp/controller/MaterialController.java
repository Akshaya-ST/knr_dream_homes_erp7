package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.GoodsReceiptNote;
import com.knrdreamhomes.erp.model.LabourRecord;
import com.knrdreamhomes.erp.model.MaterialIssue;
import com.knrdreamhomes.erp.model.MaterialPlan;
import com.knrdreamhomes.erp.service.MaterialService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/materials")
public class MaterialController {

  private final MaterialService materials;
  private final RbacService rbac;

  public MaterialController(MaterialService materials, RbacService rbac) {
    this.materials = materials;
    this.rbac = rbac;
  }

  @GetMapping("/projects/{projectId}/plans")
  public List<MaterialPlan> listPlans(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "view");
    return materials.listPlans(projectId);
  }

  @PostMapping("/projects/{projectId}/plans")
  public ResponseEntity<MaterialPlan> savePlan(
      @PathVariable String projectId,
      @RequestBody MaterialPlan plan,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "create");
    plan.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(materials.savePlan(plan));
  }

  @GetMapping("/projects/{projectId}/grns")
  public List<GoodsReceiptNote> listGrns(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "view");
    return materials.listGrns(projectId);
  }

  @PostMapping("/projects/{projectId}/grns")
  public ResponseEntity<GoodsReceiptNote> saveGrn(
      @PathVariable String projectId,
      @RequestBody GoodsReceiptNote grn,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "create");
    grn.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(materials.saveGrn(grn));
  }

  @GetMapping("/projects/{projectId}/issues")
  public List<MaterialIssue> listIssues(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "view");
    return materials.listIssues(projectId);
  }

  @PostMapping("/projects/{projectId}/issues")
  public ResponseEntity<MaterialIssue> saveIssue(
      @PathVariable String projectId,
      @RequestBody MaterialIssue issue,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "materials", "create");
    issue.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(materials.saveIssue(issue));
  }

  @GetMapping("/projects/{projectId}/labour")
  public List<LabourRecord> listLabour(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return materials.listLabour(projectId);
  }

  @PostMapping("/projects/{projectId}/labour")
  public ResponseEntity<LabourRecord> saveLabour(
      @PathVariable String projectId,
      @RequestBody LabourRecord record,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    record.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(materials.saveLabour(record));
  }
}
