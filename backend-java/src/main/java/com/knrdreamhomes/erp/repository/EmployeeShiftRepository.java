package com.knrdreamhomes.erp.repository;
import com.knrdreamhomes.erp.model.EmployeeShift;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;
public interface EmployeeShiftRepository extends JpaRepository<EmployeeShift,Long> {
 List<EmployeeShift> findByUserIdAndShiftDateBetweenOrderByShiftDateAsc(String userId,LocalDate from,LocalDate to);
 List<EmployeeShift> findByShiftDateBetweenOrderByShiftDateAsc(LocalDate from,LocalDate to);
 boolean existsByUserIdAndShiftDate(String userId,LocalDate date);
}