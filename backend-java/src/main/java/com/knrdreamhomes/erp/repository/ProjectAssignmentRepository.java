package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectAssignment;
import com.knrdreamhomes.erp.model.ProjectAssignmentId;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ProjectAssignmentRepository extends JpaRepository<ProjectAssignment, ProjectAssignmentId> {
  List<ProjectAssignment> findByProjectId(String projectId);
  List<ProjectAssignment> findByUserId(String userId);
  boolean existsByProjectIdAndUserId(String projectId, String userId);
}
