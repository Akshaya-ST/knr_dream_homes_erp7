package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.VariationCost;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface VariationCostRepository extends JpaRepository<VariationCost, String> {
  List<VariationCost> findByProjectIdOrderByVariationDateDesc(String projectId);
}
