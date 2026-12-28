package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectRisk;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ProjectRiskRepository extends JpaRepository<ProjectRisk, Long> {
  List<ProjectRisk> findByProjectIdOrderByUpdatedAtDesc(String projectId);
}
