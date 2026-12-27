package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.AttendanceRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, String> {
  List<AttendanceRecord> findByAttendanceDateOrderByUserIdAsc(LocalDate attendanceDate);
  List<AttendanceRecord> findByAttendanceDateBetweenOrderByAttendanceDateAscUserIdAsc(
      LocalDate fromDate, LocalDate toDate);
  List<AttendanceRecord> findByUserIdAndAttendanceDateBetweenOrderByAttendanceDateDesc(
      String userId, LocalDate fromDate, LocalDate toDate);
  Optional<AttendanceRecord> findByUserIdAndAttendanceDate(String userId, LocalDate attendanceDate);
}
