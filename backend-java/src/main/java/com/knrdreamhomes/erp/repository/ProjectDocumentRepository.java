package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectDocument;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ProjectDocumentRepository extends JpaRepository<ProjectDocument, Integer> {
  List<ProjectDocument> findByProjectIdOrderByUploadedAtDesc(String projectId);
}
