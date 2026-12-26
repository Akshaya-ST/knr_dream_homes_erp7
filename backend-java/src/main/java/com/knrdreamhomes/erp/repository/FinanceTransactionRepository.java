package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.FinanceTransaction;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface FinanceTransactionRepository extends JpaRepository<FinanceTransaction, Integer> {
  List<FinanceTransaction> findAllByOrderByTxnDateDesc();
  List<FinanceTransaction> findByProjectIdOrderByTxnDateDesc(String projectId);
}
