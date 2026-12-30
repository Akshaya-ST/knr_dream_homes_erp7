package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.EmployeeOnboarding;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface EmployeeOnboardingRepository extends JpaRepository<EmployeeOnboarding, Long> {
  List<EmployeeOnboarding> findAllByOrderByUpdatedAtDesc();
  Optional<EmployeeOnboarding> findByUserId(String userId);
}
