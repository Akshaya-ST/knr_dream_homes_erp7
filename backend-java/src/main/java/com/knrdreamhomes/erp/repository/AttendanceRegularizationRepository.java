package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.AttendanceRegularizationRequest;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;

public interface AttendanceRegularizationRepository
    extends JpaRepository<AttendanceRegularizationRequest, String> {
  List<AttendanceRegularizationRequest> findByUserIdOrderByCreatedAtDesc(String userId);
  List<AttendanceRegularizationRequest> findAllByOrderByCreatedAtDesc();
  boolean existsByUserIdAndAttendanceDateAndStatus(String userId, LocalDate attendanceDate, String status);
}
