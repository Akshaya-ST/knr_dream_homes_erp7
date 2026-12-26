package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.AuditLog;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.RbacService;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/audit")
public class AuditController {

  private final AuditService audit;
  private final RbacService rbac;

  public AuditController(AuditService audit, RbacService rbac) {
    this.audit = audit;
    this.rbac = rbac;
  }

  @GetMapping
  public List<AuditLog> all(Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "audit", "view");
    return audit.all();
  }

  @GetMapping("/me")
  public List<AuditLog> myLogs(Authentication auth) {
    return audit.myLogs(SecurityUtils.userId(auth));
  }
}
