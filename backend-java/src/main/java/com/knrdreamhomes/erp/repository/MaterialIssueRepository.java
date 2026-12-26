package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.MaterialIssue;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MaterialIssueRepository extends JpaRepository<MaterialIssue, String> {
  List<MaterialIssue> findByProjectIdOrderByIssueDateDesc(String projectId);
}
