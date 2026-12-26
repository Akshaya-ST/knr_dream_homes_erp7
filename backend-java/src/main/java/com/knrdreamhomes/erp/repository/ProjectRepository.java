package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.Project;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ProjectRepository extends JpaRepository<Project, String> {
  List<Project> findAllByOrderByCreatedAtDesc();
  List<Project> findByStatusIgnoreCaseOrderByCreatedAtDesc(String status);
}
