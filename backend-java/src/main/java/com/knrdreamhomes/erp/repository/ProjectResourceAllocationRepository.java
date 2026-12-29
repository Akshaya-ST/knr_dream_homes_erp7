package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectResourceAllocation;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ProjectResourceAllocationRepository extends JpaRepository<ProjectResourceAllocation, Long> {
  List<ProjectResourceAllocation> findByProjectIdOrderByStartDateAsc(String projectId);
  List<ProjectResourceAllocation> findByUserId(String userId);
}
