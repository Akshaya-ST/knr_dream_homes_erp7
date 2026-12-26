package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.ApprovalRequest;
import com.knrdreamhomes.erp.service.ApprovalService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/approvals")
public class ApprovalController {

  private final ApprovalService approvals;
  private final RbacService rbac;

  public ApprovalController(ApprovalService approvals, RbacService rbac) {
    this.approvals = approvals;
    this.rbac = rbac;
  }

  @GetMapping
  public List<ApprovalRequest> list(
      @RequestParam(required = false) String status,
      Authentication auth) {
    String role = SecurityUtils.role(auth);
    if (rbac.hasPermission(role, "approvals", "approve")) {
      return approvals.list(status);
    }
    return approvals.listBySender(SecurityUtils.userId(auth));
  }

  @PostMapping
  public ResponseEntity<ApprovalRequest> create(@RequestBody ApprovalRequest req, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "approvals", "create");
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(approvals.create(req, SecurityUtils.userId(auth)));
  }

  @PatchMapping("/{id}")
  public ApprovalRequest respond(
      @PathVariable String id,
      @RequestBody Map<String, String> body,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "approvals", "approve");
    return approvals.respond(id, body.get("status"), body.get("reason"), SecurityUtils.userId(auth));
  }
}
