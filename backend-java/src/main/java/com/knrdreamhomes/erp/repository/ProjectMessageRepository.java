package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectMessage;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ProjectMessageRepository extends JpaRepository<ProjectMessage, Integer> {
  List<ProjectMessage> findByProjectIdOrderByCreatedAtAsc(String projectId);
}
