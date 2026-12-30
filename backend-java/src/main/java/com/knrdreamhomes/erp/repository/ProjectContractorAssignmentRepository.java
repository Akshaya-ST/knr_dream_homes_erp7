package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectContractorAssignment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ProjectContractorAssignmentRepository extends JpaRepository<ProjectContractorAssignment, Long> {
  List<ProjectContractorAssignment> findByProjectIdOrderByCreatedAtDesc(String projectId);
  boolean existsByProjectIdAndContractorIdAndStatusNot(String projectId, Long contractorId, String status);
}
