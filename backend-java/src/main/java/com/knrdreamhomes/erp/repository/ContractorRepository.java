package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.Contractor;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ContractorRepository extends JpaRepository<Contractor, Long> {
  List<Contractor> findAllByOrderByCompanyNameAsc();
}
