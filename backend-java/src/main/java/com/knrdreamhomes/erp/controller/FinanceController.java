package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.FinanceTransaction;
import com.knrdreamhomes.erp.model.ProjectCostItem;
import com.knrdreamhomes.erp.model.ProjectFinancialClosure;
import com.knrdreamhomes.erp.model.VariationCost;
import com.knrdreamhomes.erp.service.FinanceService;
import com.knrdreamhomes.erp.service.RbacService;
import com.knrdreamhomes.erp.service.ProjectService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/finance")
public class FinanceController {

  private final FinanceService finance;
  private final RbacService rbac;
  private final ProjectService projects;

  public FinanceController(FinanceService finance, RbacService rbac, ProjectService projects) {
    this.finance = finance;
    this.rbac = rbac;
    this.projects = projects;
  }

  @GetMapping("/transactions")
  public List<FinanceTransaction> listTransactions(
      @RequestParam(required = false) String projectId,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "view");
    return finance.listTransactions(projectId);
  }

  @PostMapping("/transactions")
  public ResponseEntity<FinanceTransaction> addTransaction(
      @RequestBody FinanceTransaction txn,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "create");
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(finance.addTransaction(txn, SecurityUtils.userId(auth)));
  }

  @GetMapping("/projects/{projectId}/budget-forecast")
  public java.util.Map<String, Object> getBudgetForecast(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return finance.getBudgetForecast(projectId, projects.getById(projectId));
  }

  @GetMapping("/projects/{projectId}/cost-items")
  public List<ProjectCostItem> listCostItems(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return finance.listCostItems(projectId);
  }

  @PostMapping("/projects/{projectId}/cost-items")
  public ResponseEntity<ProjectCostItem> saveCostItem(
      @PathVariable String projectId,
      @RequestBody ProjectCostItem item,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "create");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    item.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED).body(finance.saveCostItem(item));
  }

  @PutMapping("/projects/{projectId}/cost-items/{itemId}")
  public ProjectCostItem updateCostItem(@PathVariable String projectId, @PathVariable Integer itemId,
      @RequestBody ProjectCostItem item, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return finance.updateCostItem(projectId, itemId, item, SecurityUtils.userId(auth));
  }

  @GetMapping("/projects/{projectId}/variations")
  public List<VariationCost> listVariations(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return finance.listVariations(projectId);
  }

  @PostMapping("/projects/{projectId}/variations")
  public ResponseEntity<VariationCost> saveVariation(
      @PathVariable String projectId,
      @RequestBody VariationCost variation,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "create");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    variation.setProjectId(projectId);
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(finance.saveVariation(variation, SecurityUtils.userId(auth)));
  }

  @GetMapping("/projects/{projectId}/closure")
  public ProjectFinancialClosure getClosure(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return finance.getClosure(projectId);
  }

  @PutMapping("/projects/{projectId}/closure")
  public ProjectFinancialClosure saveClosure(
      @PathVariable String projectId,
      @RequestBody ProjectFinancialClosure closure,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "finance", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    closure.setProjectId(projectId);
    return finance.saveClosure(closure);
  }
}
