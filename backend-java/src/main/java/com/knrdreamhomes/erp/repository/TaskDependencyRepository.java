package com.knrdreamhomes.erp.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import com.knrdreamhomes.erp.model.TaskDependency;

public interface TaskDependencyRepository extends JpaRepository<TaskDependency, Long> {
  List<TaskDependency> findByTaskIdOrderByCreatedAtAsc(Integer taskId);
  List<TaskDependency> findByDependsOnTaskId(Integer taskId);
  boolean existsByTaskIdAndDependsOnTaskId(Integer taskId, Integer dependsOnTaskId);
  void deleteByTaskIdAndId(Integer taskId, Long id);
}