package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.SafetyIncident;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SafetyIncidentRepository extends JpaRepository<SafetyIncident, String> {
  List<SafetyIncident> findByProjectIdOrderByIncidentDateDesc(String projectId);
}
