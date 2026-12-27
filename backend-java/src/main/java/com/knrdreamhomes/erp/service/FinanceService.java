package com.knrdreamhomes.erp.service;

import java.util.List;
import java.util.NoSuchElementException;
import java.util.Objects;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.model.FinanceTransaction;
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