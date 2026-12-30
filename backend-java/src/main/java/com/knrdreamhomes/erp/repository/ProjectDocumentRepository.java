package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectDocument;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface ProjectDocumentRepository extends JpaRepository<ProjectDocument, Integer> {
  List<ProjectDocument> findByProjectIdOrderByUploadedAtDesc(String projectId);
  List<ProjectDocument> findByProjectIdAndCurrentVersionTrueOrderByUploadedAtDesc(String projectId);
  List<ProjectDocument> findByProjectIdAndDocumentGroupIdOrderByVersionNumberDesc(String projectId, String documentGroupId);
  Optional<ProjectDocument> findFirstByProjectIdAndDocumentGroupIdAndCurrentVersionTrue(String projectId, String documentGroupId);
}
