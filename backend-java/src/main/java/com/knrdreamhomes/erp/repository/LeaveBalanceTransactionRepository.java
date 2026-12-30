package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.LeaveBalanceTransaction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface LeaveBalanceTransactionRepository extends JpaRepository<LeaveBalanceTransaction, Long> {
  List<LeaveBalanceTransaction> findByUserIdOrderByCreatedAtDesc(String userId);
  List<LeaveBalanceTransaction> findByUserIdAndLeaveYearOrderByCreatedAtDesc(String userId, int leaveYear);
  List<LeaveBalanceTransaction> findByLeaveYearOrderByCreatedAtDesc(int leaveYear);
  boolean existsByLeaveRequestId(String leaveRequestId);
}
