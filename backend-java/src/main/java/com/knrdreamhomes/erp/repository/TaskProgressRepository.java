package com.knrdreamhomes.erp.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import com.knrdreamhomes.erp.model.TaskProgressUpdate;

public interface TaskProgressRepository extends JpaRepository<TaskProgressUpdate, Integer> {
  List<TaskProgressUpdate> findTop100ByTaskIdOrderByCreatedAtDesc(Integer taskId);
  List<TaskProgressUpdate> findTop50ByAuthorIdOrderByCreatedAtDesc(String authorId);
}
