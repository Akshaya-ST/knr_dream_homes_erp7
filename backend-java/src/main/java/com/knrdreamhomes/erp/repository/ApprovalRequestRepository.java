package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.ApprovalRequest;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ApprovalRequestRepository extends JpaRepository<ApprovalRequest, String> {
  List<ApprovalRequest> findAllByOrderByCreatedAtDesc();
  List<ApprovalRequest> findByStatusOrderByCreatedAtDesc(String status);
  List<ApprovalRequest> findBySenderIdOrderByCreatedAtDesc(String senderId);
}
