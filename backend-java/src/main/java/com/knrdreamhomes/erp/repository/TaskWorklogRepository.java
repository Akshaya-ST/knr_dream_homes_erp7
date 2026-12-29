package com.knrdreamhomes.erp.repository;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import com.knrdreamhomes.erp.model.TaskWorklog;

public interface TaskWorklogRepository extends JpaRepository<TaskWorklog, Integer> {
  List<TaskWorklog> findByTaskIdOrderByWorkDateDescCreatedAtDesc(Integer taskId);

  List<TaskWorklog> findByUserIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
      String userId, LocalDate from, LocalDate to);

  List<TaskWorklog> findByProjectIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
      String projectId, LocalDate from, LocalDate to);

  List<TaskWorklog> findByWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
      LocalDate from, LocalDate to);

  @Query("select sum(w.hours) from TaskWorklog w where w.userId = :userId and w.workDate = :workDate")
  BigDecimal sumHoursForUserAndDate(@Param("userId") String userId,
      @Param("workDate") LocalDate workDate);
}
