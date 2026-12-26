package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface UserRepository extends JpaRepository<User, String> {

  @Query("SELECT u FROM User u WHERE LOWER(u.username) = LOWER(:q) " +
         "OR LOWER(u.email) = LOWER(:q) " +
         "OR LOWER(u.employeeCode) = LOWER(:q) " +
         "OR u.mobile = :q")
  Optional<User> findByIdentifier(@Param("q") String q);

  boolean existsByUsernameIgnoreCase(String username);
  boolean existsByEmailIgnoreCase(String email);
  boolean existsByEmployeeCodeIgnoreCase(String employeeCode);
  List<User> findByActiveTrueOrderByFullNameAsc();
}
