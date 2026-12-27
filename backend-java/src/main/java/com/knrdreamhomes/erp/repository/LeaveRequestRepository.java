package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.LeaveRequest;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface LeaveRequestRepository extends JpaRepository<LeaveRequest, String> {
  List<LeaveRequest> findByUserIdOrderByAppliedAtDesc(String userId);
  List<LeaveRequest> findAllByOrderByAppliedAtDesc();
}
