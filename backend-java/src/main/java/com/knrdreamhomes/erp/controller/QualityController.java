package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.CubeTestReport;
import com.knrdreamhomes.erp.model.HandoverChecklist;
import com.knrdreamhomes.erp.model.LeakTestRecord;
import com.knrdreamhomes.erp.model.MaterialTestCertificate;
import com.knrdreamhomes.erp.model.SafetyIncident;
import com.knrdreamhomes.erp.model.SnagItem;
import com.knrdreamhomes.erp.service.QualityService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/quality")
public class QualityController {

  private final QualityService quality;
  private final RbacService rbac;

  public QualityController(QualityService quality, RbacService rbac) {
    this.quality = quality;
    this.rbac = rbac;
  }

  @GetMapping("/projects/{projectId}/cube-tests")
  public List<CubeTestReport> listCubeTests(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return quality.listCubeTests(projectId);
  }

  @PostMapping("/projects/{projectId}/cube-tests")
  public ResponseEntity<CubeTestReport> saveCubeTest(
      @PathVariable String projectId,
      @RequestBody CubeTestReport report,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    report.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(quality.saveCubeTest(report));
  }

  @GetMapping("/projects/{projectId}/certificates")
  public List<MaterialTestCertificate> listCertificates(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return quality.listCertificates(projectId);
  }

  @PostMapping("/projects/{projectId}/certificates")
  public ResponseEntity<MaterialTestCertificate> saveCertificate(
      @PathVariable String projectId,
      @RequestBody MaterialTestCertificate cert,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    cert.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(quality.saveCertificate(cert));
  }

  @GetMapping("/projects/{projectId}/leak-tests")
  public List<LeakTestRecord> listLeakTests(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return quality.listLeakTests(projectId);
  }

  @PostMapping("/projects/{projectId}/leak-tests")
  public ResponseEntity<LeakTestRecord> saveLeakTest(
      @PathVariable String projectId,
      @RequestBody LeakTestRecord record,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    record.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(quality.saveLeakTest(record));
  }

  @GetMapping("/projects/{projectId}/incidents")
  public List<SafetyIncident> listIncidents(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return quality.listIncidents(projectId);
  }

  @PostMapping("/projects/{projectId}/incidents")
  public ResponseEntity<SafetyIncident> saveIncident(
      @PathVariable String projectId,
      @RequestBody SafetyIncident incident,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    incident.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(quality.saveIncident(incident));
  }

  @GetMapping("/projects/{projectId}/snags")
  public List<SnagItem> listSnags(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "view");
    return quality.listSnags(projectId);
  }

  @PostMapping("/projects/{projectId}/snags")
  public ResponseEntity<SnagItem> saveSnag(
      @PathVariable String projectId,
      @RequestBody SnagItem snag,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "create");
    snag.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(quality.saveSnag(snag));
  }

  @GetMapping("/projects/{projectId}/handover")
  public HandoverChecklist getHandover(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    return quality.getHandover(projectId);
  }

  @PutMapping("/projects/{projectId}/handover")
  public HandoverChecklist saveHandover(
      @PathVariable String projectId,
      @RequestBody HandoverChecklist checklist,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "site", "approve");
    checklist.setProjectId(projectId);
    return quality.saveHandover(checklist);
  }
}
