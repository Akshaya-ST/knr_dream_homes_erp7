package com.knrdreamhomes.erp.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import com.knrdreamhomes.erp.model.ProjectMilestone;

public interface ProjectMilestoneRepository extends JpaRepository<ProjectMilestone,Long> {
  List<ProjectMilestone> findByProjectIdOrderByTargetDateAscIdAsc(String projectId);
}