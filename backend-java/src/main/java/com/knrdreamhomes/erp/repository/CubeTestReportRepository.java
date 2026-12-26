package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.CubeTestReport;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CubeTestReportRepository extends JpaRepository<CubeTestReport, String> {
  List<CubeTestReport> findByProjectIdOrderByTestDateDesc(String projectId);
}
