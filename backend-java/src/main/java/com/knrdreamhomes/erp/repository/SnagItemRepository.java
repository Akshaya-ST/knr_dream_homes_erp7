package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.SnagItem;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SnagItemRepository extends JpaRepository<SnagItem, String> {
  List<SnagItem> findByProjectId(String projectId);
}
