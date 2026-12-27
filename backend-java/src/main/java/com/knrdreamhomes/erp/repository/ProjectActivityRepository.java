package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectActivity;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ProjectActivityRepository extends JpaRepository<ProjectActivity, Long> {
  List<ProjectActivity> findTop200ByProjectIdOrderByCreatedAtDesc(String projectId);
}
