package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.MaterialPlan;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MaterialPlanRepository extends JpaRepository<MaterialPlan, Integer> {
  List<MaterialPlan> findByProjectId(String projectId);
}
