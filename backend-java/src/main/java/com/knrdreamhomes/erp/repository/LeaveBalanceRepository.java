package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.LeaveBalance;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface LeaveBalanceRepository extends JpaRepository<LeaveBalance, Long> {
  List<LeaveBalance> findByUserIdAndLeaveYearOrderByLeaveTypeAsc(String userId, int leaveYear);
  List<LeaveBalance> findByLeaveYearOrderByUserIdAscLeaveTypeAsc(int leaveYear);
  Optional<LeaveBalance> findByUserIdAndLeaveYearAndLeaveType(String userId, int leaveYear, String leaveType);
}
