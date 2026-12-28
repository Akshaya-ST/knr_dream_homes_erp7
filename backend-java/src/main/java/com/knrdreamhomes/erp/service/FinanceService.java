package com.knrdreamhomes.erp.service;

import java.util.List;
import java.util.Objects;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.model.FinanceTransaction;
import com.knrdreamhomes.erp.model.Project;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.Map;
import com.knrdreamhomes.erp.model.ProjectCostItem;
import com.knrdreamhomes.erp.model.ProjectFinancialClosure;
import com.knrdreamhomes.erp.model.VariationCost;
import com.knrdreamhomes.erp.repository.FinanceTransactionRepository;
import com.knrdreamhomes.erp.repository.ProjectCostItemRepository;
import com.knrdreamhomes.erp.repository.ProjectFinancialClosureRepository;
import com.knrdreamhomes.erp.repository.VariationCostRepository;

@Service
public class FinanceService {

  private final FinanceTransactionRepository transactions;
  private final ProjectCostItemRepository costItems;
  private final VariationCostRepository variations;
  private final ProjectFinancialClosureRepository closures;
  private final AuditService audit;

  public FinanceService(
      FinanceTransactionRepository transactions,
      ProjectCostItemRepository costItems,
      VariationCostRepository variations,
      ProjectFinancialClosureRepository closures,
      AuditService audit) {
    this.transactions = transactions;
    this.costItems = costItems;
    this.variations = variations;
    this.closures = closures;
    this.audit = audit;
  }

  public List<FinanceTransaction> listTransactions(String projectId) {
    if (projectId == null || projectId.isBlank()) {
      return transactions.findAllByOrderByTxnDateDesc();
    }
    return transactions.findByProjectIdOrderByTxnDateDesc(projectId);
  }

  @Transactional
  public FinanceTransaction addTransaction(FinanceTransaction txn, String actorId) {
    if (txn.getTitle() == null || txn.getTitle().isBlank()) {
      throw new IllegalArgumentException("Transaction title is required");
    }
    if (txn.getAmount() <= 0) {
      throw new IllegalArgumentException("Amount must be greater than zero");
    }
    txn.setCreatedBy(actorId);
    FinanceTransaction saved = transactions.save(txn);
    audit.log(actorId, actorId, "approval", "Recorded transaction " + saved.getTitle() + " (" + saved.getAmount() + ")");
    return saved;
  }

  public Map<String, Object> getBudgetForecast(String projectId, Project project) {
    List<ProjectCostItem> rows = costItems.findByProjectId(projectId);
    long planned = rows.stream().mapToLong(ProjectCostItem::getEstimatedCost).sum();
    long actual = rows.stream().mapToLong(ProjectCostItem::getActualCost).sum();
    long approvedVariations = variations.findByProjectIdOrderByVariationDateDesc(projectId)
        .stream().filter(VariationCost::isApproved).mapToLong(VariationCost::getAmount).sum();
    long budget = Math.max(0L, planned + approvedVariations);
    double elapsed = 0.0;
    String method;
    long forecast;
    LocalDate start = project.getStartDate();
    LocalDate target = project.getTargetDate();
    if (start != null && target != null && target.isAfter(start)) {
      long totalDays = Math.max(1L, ChronoUnit.DAYS.between(start, target));
      long elapsedDays = Math.max(0L, ChronoUnit.DAYS.between(start, LocalDate.now()));
      elapsed = Math.min(1.0, (double) elapsedDays / totalDays);
    }
    if (elapsed > 0.0 && actual > 0L) {
      forecast = Math.round(actual / elapsed);
      method = "Schedule elapsed-time burn-rate projection";
    } else {
      forecast = Math.max(actual, budget);
      method = actual == 0L
          ? "Baseline fallback: no actual cost has been recorded yet"
          : "Baseline fallback: project dates are unavailable or have not started";
    }
    Map<String, Object> result = new LinkedHashMap<>();
    result.put("projectId", projectId);
    result.put("plannedCost", planned);
    result.put("approvedVariations", approvedVariations);
    result.put("approvedBudget", budget);
    result.put("actualCost", actual);
    result.put("remainingBudget", budget - actual);
    result.put("budgetUtilizationPercent", budget == 0 ? 0.0 : (double) actual * 100.0 / budget);
    result.put("forecastAtCompletion", forecast);
    result.put("projectedVariance", budget - forecast);
    result.put("overBudgetRisk", forecast > budget);
    result.put("elapsedSchedulePercent", elapsed * 100.0);
    result.put("forecastMethod", method);
    result.put("asOfDate", LocalDate.now().toString());
    return result;
  }

  @Transactional
  public ProjectCostItem updateCostItem(String projectId, Integer itemId, ProjectCostItem patch, String actorId) {
    if (patch.getCategory() == null || patch.getCategory().isBlank()) {
      throw new IllegalArgumentException("Cost category is required");
    }
    if (patch.getEstimatedCost() < 0 || patch.getActualCost() < 0) {
      throw new IllegalArgumentException("Costs cannot be negative");
    }
    ProjectCostItem existing = costItems.findById(itemId)
        .orElseThrow(() -> new java.util.NoSuchElementException("Project cost item not found"));
    if (!Objects.equals(existing.getProjectId(), projectId)) {
      throw new SecurityException("Cost item does not belong to this project");
    }
    existing.setCategory(patch.getCategory().trim());
    existing.setEstimatedCost(patch.getEstimatedCost());
    existing.setActualCost(patch.getActualCost());
    existing.setRemarks(patch.getRemarks());
    ProjectCostItem saved = costItems.save(existing);
    audit.log(actorId, actorId, "approval", "Updated project cost item " + saved.getCategory() + " for " + projectId);
    return saved;
  }

  public List<ProjectCostItem> listCostItems(String projectId) {
    return costItems.findByProjectId(projectId);
  }

  @Transactional
  public ProjectCostItem saveCostItem(ProjectCostItem item) {
    return costItems.save(Objects.requireNonNull(item, "Cost item is required"));
  }

  public List<VariationCost> listVariations(String projectId) {
    return variations.findByProjectIdOrderByVariationDateDesc(projectId);
  }

  @Transactional
  public VariationCost saveVariation(VariationCost variation, String actorId) {
    if (variation.getId() == null || variation.getId().isBlank()) {
      String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase();
      variation.setId("VAR-" + suffix);
    }
    VariationCost saved = variations.save(variation);
    audit.log(actorId, actorId, "approval", "Saved variation cost " + saved.getId());
    return saved;
  }

  public ProjectFinancialClosure getClosure(String projectId) {
    String requiredProjectId = Objects.requireNonNull(projectId, "Project id is required");
    return closures.findById(requiredProjectId)
        .orElseGet(() -> {
          ProjectFinancialClosure empty = new ProjectFinancialClosure();
          empty.setProjectId(requiredProjectId);
          return empty;
        });
  }

  @Transactional
  public ProjectFinancialClosure saveClosure(ProjectFinancialClosure closure) {
    return closures.save(Objects.requireNonNull(closure, "Financial closure is required"));
  }
}