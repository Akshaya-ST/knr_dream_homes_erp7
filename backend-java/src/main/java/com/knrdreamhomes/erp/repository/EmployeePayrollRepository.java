package com.knrdreamhomes.erp.repository;
import com.knrdreamhomes.erp.model.EmployeePayroll;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
public interface EmployeePayrollRepository extends JpaRepository<EmployeePayroll,Long> {
 List<EmployeePayroll> findByUserIdOrderByPayPeriodDesc(String userId);
 List<EmployeePayroll> findAllByOrderByPayPeriodDesc();
}