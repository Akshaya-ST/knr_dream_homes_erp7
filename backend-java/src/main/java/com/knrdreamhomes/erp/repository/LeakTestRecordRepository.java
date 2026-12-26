package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.LeakTestRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface LeakTestRecordRepository extends JpaRepository<LeakTestRecord, String> {
  List<LeakTestRecord> findByProjectIdOrderByTestDateDesc(String projectId);
}
