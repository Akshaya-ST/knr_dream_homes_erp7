package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.TaskComment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface TaskCommentRepository extends JpaRepository<TaskComment, Integer> {
  List<TaskComment> findByTaskIdOrderByCreatedAtAsc(Integer taskId);
}
