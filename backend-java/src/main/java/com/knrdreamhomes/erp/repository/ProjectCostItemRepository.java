package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectCostItem;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ProjectCostItemRepository extends JpaRepository<ProjectCostItem, Integer> {
  List<ProjectCostItem> findByProjectId(String projectId);
}
