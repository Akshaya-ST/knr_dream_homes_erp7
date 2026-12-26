package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.TaskItem;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TaskRepository extends JpaRepository<TaskItem, Integer> {
  List<TaskItem> findAllByOrderByDueDateAsc();
  List<TaskItem> findByAssignedToOrderByDueDateAsc(String assignedTo);
}
