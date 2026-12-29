package com.knrdreamhomes.erp.repository;
import com.knrdreamhomes.erp.model.EmployeeDocument;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
public interface EmployeeDocumentRepository extends JpaRepository<EmployeeDocument,Long> {
 List<EmployeeDocument> findByUserIdOrderByUploadedAtDesc(String userId);
 List<EmployeeDocument> findAllByOrderByUploadedAtDesc();
 Optional<EmployeeDocument> findByIdAndUserId(Long id,String userId);
}