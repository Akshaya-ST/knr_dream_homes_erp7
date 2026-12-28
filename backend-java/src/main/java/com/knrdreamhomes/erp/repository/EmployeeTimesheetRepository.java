package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.EmployeeTimesheet;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface EmployeeTimesheetRepository extends JpaRepository<EmployeeTimesheet, Long> {
  Optional<EmployeeTimesheet> findByProjectIdAndUserIdAndPeriodStartAndPeriodEnd(
      String projectId, String userId, LocalDate periodStart, LocalDate periodEnd);
  List<EmployeeTimesheet> findByUserIdOrderBySubmittedAtDesc(String userId);
  List<EmployeeTimesheet> findByProjectIdAndStatusOrderBySubmittedAtAsc(String projectId, String status);
  List<EmployeeTimesheet> findByProjectIdOrderBySubmittedAtDesc(String projectId);

  @Query("select case when count(t) > 0 then true else false end from EmployeeTimesheet t " +
      "where t.projectId = :projectId and t.userId = :userId " +
      "and t.status in ('SUBMITTED','APPROVED') " +
      "and t.periodStart <= :workDate and t.periodEnd >= :workDate")
  boolean isWorkDateLocked(@Param("projectId") String projectId,
      @Param("userId") String userId, @Param("workDate") LocalDate workDate);
}