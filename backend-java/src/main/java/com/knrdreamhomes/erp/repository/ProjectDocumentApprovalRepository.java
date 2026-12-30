package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ProjectDocumentApproval;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProjectDocumentApprovalRepository extends JpaRepository<ProjectDocumentApproval, Long> {
  List<ProjectDocumentApproval> findByProjectIdAndDocumentIdOrderBySubmittedAtDesc(String projectId, Integer documentId);
  Optional<ProjectDocumentApproval> findFirstByProjectIdAndDocumentIdAndStatusOrderBySubmittedAtDesc(String projectId, Integer documentId, String status);
}