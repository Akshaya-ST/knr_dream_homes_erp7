package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.MaterialTestCertificate;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MaterialTestCertificateRepository extends JpaRepository<MaterialTestCertificate, String> {
  List<MaterialTestCertificate> findByProjectIdOrderByCertDateDesc(String projectId);
}
