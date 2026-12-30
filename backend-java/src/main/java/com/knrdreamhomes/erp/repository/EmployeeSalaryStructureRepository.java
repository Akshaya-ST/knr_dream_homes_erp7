package com.knrdreamhomes.erp.repository;
import com.knrdreamhomes.erp.model.EmployeeSalaryStructure;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
public interface EmployeeSalaryStructureRepository extends JpaRepository<EmployeeSalaryStructure,Long> {
  Optional<EmployeeSalaryStructure> findByUserId(String userId);
  List<EmployeeSalaryStructure> findAllByOrderByEmployeeNameAsc();
}
