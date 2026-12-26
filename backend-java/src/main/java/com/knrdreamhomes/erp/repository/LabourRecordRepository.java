package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.LabourRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface LabourRecordRepository extends JpaRepository<LabourRecord, String> {
  List<LabourRecord> findByProjectIdOrderByWorkDateDesc(String projectId);
}
