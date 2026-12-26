package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectStage;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ProjectStageRepository extends JpaRepository<ProjectStage, Integer> {
  List<ProjectStage> findByProjectIdOrderByStageNumberAsc(String projectId);
  Optional<ProjectStage> findByProjectIdAndStageNumber(String projectId, int stageNumber);
}
